import CryptoKit
import Foundation
import Network
import Security

private let queue = DispatchQueue(label: "FlClash.instanceSync")
private let limit = 128 * 1024 * 1024
private let magic = Data("FCS1".utf8)
private let usageMagic = Data("FCU1".utf8)
private let queryLimit = 16 * 1024
private let pageLimit = 2 * 1024 * 1024

private func header(_ tag: Data, _ count: Int) -> Data {
    var length = UInt32(count).bigEndian
    return withUnsafeBytes(of: &length) { tag + Data($0) }
}
private let pskSuite = tls_ciphersuite_t(rawValue: TLS_PSK_WITH_AES_128_GCM_SHA256)!
private let ack = Data("OK".utf8)

private func parameters(_ secret: String) -> NWParameters {
    let tls = NWProtocolTLS.Options()
    let options = tls.securityProtocolOptions
    let key = Data(SHA256.hash(data: Data(secret.utf8)))
    let identity = Data("FlClash instance sync v1".utf8)
    key.withUnsafeBytes { keyBytes in
        identity.withUnsafeBytes { identityBytes in
            sec_protocol_options_add_pre_shared_key(options, DispatchData(bytes: keyBytes) as dispatch_data_t,
                                                    DispatchData(bytes: identityBytes) as dispatch_data_t)
        }
    }
    sec_protocol_options_set_tls_resumption_enabled(options, false)
    sec_protocol_options_set_tls_tickets_enabled(options, false)
    sec_protocol_options_set_min_tls_protocol_version(options, .TLSv12)
    sec_protocol_options_set_max_tls_protocol_version(options, .TLSv12)
    sec_protocol_options_append_tls_ciphersuite(options, pskSuite)
    return NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
}

private final class Transfer {
    let connection: NWConnection
    private var completion: ((Bool) -> Void)?
    private var deadline: DispatchWorkItem?
    private(set) var active = true

    init(_ connection: NWConnection, completion: @escaping (Bool) -> Void) {
        self.connection = connection
        self.completion = completion
    }

    private func expire(after seconds: Int) {
        deadline?.cancel()
        let timeout = DispatchWorkItem { [weak self] in self?.finish(false) }
        deadline = timeout
        queue.asyncAfter(deadline: .now() + .seconds(seconds), execute: timeout)
    }

    func start(_ ready: @escaping () -> Void) {
        expire(after: 10)
        connection.stateUpdateHandler = { [self] state in
            guard active else { return }
            switch state {
            case .ready:
                guard let tls = connection.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata,
                      sec_protocol_metadata_get_negotiated_tls_ciphersuite(tls.securityProtocolMetadata)
                        == pskSuite else { finish(false); return }
                expire(after: 120)
                ready()
            case .waiting, .failed, .cancelled: finish(false)
            default: break
            }
        }
        connection.start(queue: queue)
    }

    func receive(_ length: Int, then: @escaping (Data) -> Void) {
        connection.receive(minimumIncompleteLength: length, maximumLength: length) { data, _, _, error in
            guard self.active else { return }
            guard error == nil, let data, data.count == length else { self.finish(false); return }
            then(data)
        }
    }

    func send(_ data: Data, then: @escaping () -> Void) {
        connection.send(content: data, completion: .contentProcessed { error in
            guard self.active else { return }
            if error == nil { then() } else { self.finish(false) }
        })
    }

    func finish(_ success: Bool) {
        guard active else { return }
        active = false
        deadline?.cancel()
        connection.stateUpdateHandler = nil
        connection.cancel()
        completion?(success)
        completion = nil
    }
}

final class InstanceSync {
    typealias Apply = (String, @escaping (Bool) -> Void) -> Void
    typealias ReadUsage = (String, @escaping (String?) -> Void) -> Void
    private let apply: Apply
    private let readUsage: ReadUsage
    private let status: (String) -> Void
    private let interfaceName: String
    private var listener: NWListener?
    private var boundIndex: Int?
    private var timer: DispatchSourceTimer?
    private var incoming = [UUID: Transfer]()
    private var snapshotID: UUID?
    private var applying = false
    private var lastStatus: String?

    init(interfaceName: String = "utun4", status: @escaping (String) -> Void, apply: @escaping Apply,
         readUsage: @escaping ReadUsage = { _, done in done(nil) }) {
        self.interfaceName = interfaceName
        self.status = status
        self.apply = apply
        self.readUsage = readUsage
    }

    func configure(port: UInt16?, secret: String) {
        queue.async {
            self.timer?.cancel()
            self.timer = nil
            self.stopListening()
            guard let port, port != 0, secret.utf8.count >= 16 else { self.report("off"); return }
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: 3)
            timer.setEventHandler { [weak self] in self?.bind(port: port, secret: secret) }
            self.timer = timer
            timer.resume()
        }
    }

    private func stopListening() {
        listener?.cancel()
        listener = nil
        boundIndex = nil
        for transfer in Array(incoming.values) { transfer.finish(false) }
    }

    private func report(_ value: String) {
        if lastStatus != value {
            lastStatus = value
            status(value)
        }
    }

    private func bind(port: UInt16, secret: String) {
        // A scoped address resolves the named interface even when it is not the default route.
        let interface = IPv6Address("fe80::1%" + interfaceName)?.interface
        guard let interface, interface.name == interfaceName else {
            stopListening()
            report("unavailable")
            return
        }
        if listener != nil && boundIndex == interface.index { return }
        stopListening()
        do {
            let options = parameters(secret)
            options.requiredInterface = interface
            let next = try NWListener(using: options, on: NWEndpoint.Port(rawValue: port)!)
            listener = next
            boundIndex = interface.index
            next.stateUpdateHandler = { [weak self, weak next] state in
                guard let self, let next, listener === next else { return }
                switch state {
                case .ready: report("ready")
                case .failed: stopListening(); report("failed")
                case .waiting: report("unavailable")
                default: break
                }
            }
            next.newConnectionHandler = { [weak self, weak next] connection in
                guard let self, let next, listener === next, incoming.count < 4 else {
                    connection.cancel()
                    return
                }
                accept(connection)
            }
            next.start(queue: queue)
        } catch { report("failed") }
    }

    private func accept(_ connection: NWConnection) {
        let id = UUID()
        let transfer = Transfer(connection) { [weak self] _ in
            self?.incoming[id] = nil
            if self?.snapshotID == id { self?.snapshotID = nil }
        }
        incoming[id] = transfer
        transfer.start {
            transfer.receive(8) { header in
                let length = header.suffix(4).reduce(0) { ($0 << 8) | Int($1) }
                if header.prefix(4) == usageMagic {
                    guard (1...queryLimit).contains(length) else { transfer.finish(false); return }
                    self.receiveUsage(transfer, length)
                    return
                }
                guard header.prefix(4) == magic, (1...limit).contains(length),
                      self.snapshotID == nil, !self.applying else { transfer.finish(false); return }
                self.snapshotID = id
                let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                guard FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600]),
                      let handle = try? FileHandle(forWritingTo: file) else { transfer.finish(false); return }
                self.receiveFile(transfer, length, file, handle)
            }
        }
    }

    private func receiveUsage(_ transfer: Transfer, _ length: Int) {
        transfer.receive(length) { bytes in
            guard let query = String(data: bytes, encoding: .utf8) else { transfer.finish(false); return }
            self.readUsage(query) { page in
                queue.async {
                    guard transfer.active else { return }
                    guard let page, (1...pageLimit).contains(page.utf8.count) else { transfer.finish(false); return }
                    let bytes = Data(page.utf8)
                    transfer.send(header(usageMagic, bytes.count) + bytes) { transfer.finish(true) }
                }
            }
        }
    }

    static func queryUsage(host: String, port: UInt16, secret: String, query: String,
                           completion: @escaping (String?) -> Void) {
        queue.async {
            guard let port = NWEndpoint.Port(rawValue: port), port.rawValue > 0, secret.utf8.count >= 16,
                  (1...queryLimit).contains(query.utf8.count) else { completion(nil); return }
            let request = Data(query.utf8)
            var page: String?
            let transfer = Transfer(NWConnection(host: NWEndpoint.Host(host), port: port, using: parameters(secret))) {
                completion($0 ? page : nil)
            }
            transfer.start {
                transfer.send(header(usageMagic, request.count) + request) {
                    transfer.receive(8) { response in
                        let size = response.suffix(4).reduce(0) { ($0 << 8) | Int($1) }
                        guard response.prefix(4) == usageMagic, (1...pageLimit).contains(size) else { transfer.finish(false); return }
                        transfer.receive(size) { data in
                            page = String(data: data, encoding: .utf8)
                            transfer.finish(page != nil)
                        }
                    }
                }
            }
        }
    }

    private func receiveFile(_ transfer: Transfer, _ remaining: Int, _ file: URL, _ handle: FileHandle) {
        // The receive closure owns the file until the last chunk or a cancelled connection.
        let temp = TempFile(file, handle)
        func read(_ left: Int) {
            transfer.receive(min(left, 65536)) { data in
                do {
                    try temp.handle.write(contentsOf: data)
                    if left > data.count { read(left - data.count); return }
                    try temp.handle.close()
                    self.applying = true
                    self.apply(temp.url.path) { success in
                        queue.async {
                            withExtendedLifetime(temp) {}
                            self.applying = false
                            guard success && transfer.active else { transfer.finish(false); return }
                            transfer.send(ack) { transfer.finish(true) }
                        }
                    }
                } catch { transfer.finish(false) }
            }
        }
        read(remaining)
    }

    static func push(host: String, port: UInt16, secret: String, path: String, completion: @escaping (Bool) -> Void) {
        queue.async {
            guard let port = NWEndpoint.Port(rawValue: port), port.rawValue > 0, secret.utf8.count >= 16,
                  let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped),
                  (1...limit).contains(data.count) else { completion(false); return }
            let transfer = Transfer(NWConnection(host: NWEndpoint.Host(host), port: port, using: parameters(secret)),
                                    completion: completion)
            transfer.start {
                var length = UInt32(data.count).bigEndian
                let header = withUnsafeBytes(of: &length) { magic + Data($0) }
                transfer.send(header) {
                    transfer.send(data) {
                        transfer.receive(ack.count) { transfer.finish($0 == ack) }
                    }
                }
            }
        }
    }
}

private final class TempFile {
    let url: URL
    let handle: FileHandle

    init(_ url: URL, _ handle: FileHandle) {
        self.url = url
        self.handle = handle
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}
