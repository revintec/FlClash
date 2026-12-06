import CryptoKit
import Foundation
import Network
import Security

private let queue = DispatchQueue(label: "FlClash.instanceSync")
private let limit = 128 * 1024 * 1024
private let magic = Data("FCS2".utf8)
private let legacyMagic = Data("FCS1".utf8)
private let usageMagic = Data("FCU1".utf8)
private let queryLimit = 16 * 1024
private let pageLimit = 2 * 1024 * 1024
private let versionLimit = 128
private let quotaMagic = Data("FCQ1".utf8)
private let editQuotaMagic = Data("FCM1".utf8)
private let quotaLimit = 256
private let versionExchange = "flclash-sync-versions"
private let quotaPreview = SyncVersion(app: "0.9.5-syncpreview.1+2026110401", sync: "1.0")

struct SyncVersion {
    let app: String
    let sync: String

    var valid: Bool { validVersion(app) && validVersion(sync) }
}

private func header(_ tag: Data, _ count: Int) -> Data {
    var length = UInt32(count).bigEndian
    return withUnsafeBytes(of: &length) { tag + Data($0) }
}

private func frameLength(_ data: Data) -> Int {
    data.suffix(4).reduce(0) { ($0 << 8) | Int($1) }
}

private func validVersion(_ version: String) -> Bool {
    (1...versionLimit).contains(version.utf8.count) && version.utf8.allSatisfy {
        (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [43, 45, 46].contains($0)
    }
}

private func versionFrame(_ version: String) -> Data {
    header(magic, version.utf8.count) + Data(version.utf8)
}
private let pskSuite = tls_ciphersuite_t(rawValue: TLS_PSK_WITH_AES_128_GCM_SHA256)!

enum SnapshotReply: String {
    case applied = "OK"
    case blockLocalDestinationsRequired = "LB"
    case versionMismatch = "VM"
    case versionUnavailable = "NV"
    case quotaUnavailable = "QU"
    case invalidSnapshot = "IV"
    case failed = "ER"
}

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
    sec_protocol_options_add_tls_application_protocol(options, versionExchange)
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
    private var usesReleaseLabels = false
    var peerVersion: String?

    var helloLimit: Int { usesReleaseLabels ? 2 * versionLimit + 1 : versionLimit }

    func hello(_ local: SyncVersion, compatible: Bool = true) -> Data {
        if usesReleaseLabels { return versionFrame(local.sync + "/" + local.app) }
        // The quota preview knows its format only by the app label it shipped with.
        return versionFrame(compatible && local.sync == quotaPreview.sync ? quotaPreview.app : local.app)
    }

    func decodeHello(_ data: Data) -> SyncVersion? {
        guard let label = String(data: data, encoding: .utf8) else { return nil }
        if usesReleaseLabels {
            let parts = label.components(separatedBy: "/")
            guard parts.count == 2 else { return nil }
            let peer = SyncVersion(app: parts[1], sync: parts[0])
            return peer.valid ? peer : nil
        }
        guard validVersion(label) else { return nil }
        return label == quotaPreview.app ? quotaPreview : SyncVersion(app: label, sync: "")
    }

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
                if let name = sec_protocol_metadata_get_negotiated_protocol(tls.securityProtocolMetadata) {
                    usesReleaseLabels = String(cString: name) == versionExchange
                }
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
    typealias Apply = (String, String, String?, @escaping (SnapshotReply?) -> Void) -> Void
    typealias ReadQuota = (@escaping (String?) -> Void) -> Void
    typealias ReadUsage = (String, @escaping (String?) -> Void) -> Void
    private let apply: Apply
    private let readQuota: ReadQuota
    typealias EditQuota = (String, @escaping (SnapshotReply) -> Void) -> Void
    private let editQuota: EditQuota
    private let readUsage: ReadUsage
    private let status: (String) -> Void
    private let versionMismatch: (SyncVersion?) -> Void
    private let interfaceName: String
    private var listener: NWListener?
    private var boundIndex: Int?
    private var timer: DispatchSourceTimer?
    private var incoming = [UUID: Transfer]()
    private var snapshotID: UUID?
    private var applying = false
    private var lastStatus: String?

    init(interfaceName: String = "utun4", status: @escaping (String) -> Void,
         versionMismatch: @escaping (SyncVersion?) -> Void = { _ in }, apply: @escaping Apply,
         readQuota: @escaping ReadQuota = { done in done(nil) },
         editQuota: @escaping EditQuota = { _, done in done(.failed) },
         readUsage: @escaping ReadUsage = { _, done in done(nil) }) {
        self.interfaceName = interfaceName
        self.status = status
        self.versionMismatch = versionMismatch
        self.apply = apply
        self.editQuota = editQuota
        self.readQuota = readQuota
        self.readUsage = readUsage
    }

    func configure(port: UInt16?, secret: String, version: String = "", syncVersion: String = "") {
        let release = SyncVersion(app: version, sync: syncVersion)
        queue.async {
            self.timer?.cancel()
            self.timer = nil
            self.stopListening()
            guard let port, port != 0, secret.utf8.count >= 16, release.valid else { self.report("off"); return }
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: 3)
            timer.setEventHandler { [weak self] in self?.bind(port: port, secret: secret, version: release) }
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

    private func bind(port: UInt16, secret: String, version: SyncVersion) {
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
                accept(connection, version: version)
            }
            next.start(queue: queue)
        } catch { report("failed") }
    }

    private func accept(_ connection: NWConnection, version: SyncVersion) {
        let id = UUID()
        let transfer = Transfer(connection) { [weak self] _ in
            self?.incoming[id] = nil
            if self?.snapshotID == id { self?.snapshotID = nil }
        }
        incoming[id] = transfer
        transfer.start {
            transfer.receive(8) { header in
                let length = frameLength(header)
                if header.prefix(4) == usageMagic {
                    guard (1...queryLimit).contains(length) else { transfer.finish(false); return }
                    self.receiveUsage(transfer, length)
                    return
                }
                if header.prefix(4) == legacyMagic {
                    self.versionMismatch(nil)
                    transfer.finish(false)
                    return
                }
                guard header.prefix(4) == magic, (1...transfer.helloLimit).contains(length) else { transfer.finish(false); return }
                transfer.receive(length) { data in
                    let peer = transfer.decodeHello(data)
                    let matches = peer?.sync == version.sync
                    transfer.peerVersion = peer?.app
                    if !matches { self.versionMismatch(peer) }
                    transfer.send(transfer.hello(version, compatible: matches)) {
                        guard matches else { transfer.finish(false); return }
                        self.receiveQuotaRequest(transfer, id: id)
                    }
                }
            }
        }
    }

    private func receiveQuotaRequest(_ transfer: Transfer, id: UUID) {
        transfer.receive(8) { frame in
            let length = frameLength(frame)
            if frame.prefix(4) == editQuotaMagic {
                guard (1...quotaLimit).contains(length) else { transfer.finish(false); return }
                transfer.receive(length) { bytes in
                    guard let options = String(data: bytes, encoding: .utf8) else { transfer.finish(false); return }
                    self.editQuota(options) { result in
                        queue.async {
                            guard transfer.active else { return }
                            transfer.send(Data(result.rawValue.utf8)) { transfer.finish(true) }
                        }
                    }
                }
                return
            }
            guard frame.prefix(4) == quotaMagic, length <= quotaLimit else { transfer.finish(false); return }
            if length == 0 {
                self.readQuota { reading in
                    queue.async {
                        guard transfer.active else { return }
                        let bytes = reading.map { Data($0.utf8) } ?? Data()
                        guard bytes.count <= quotaLimit else { transfer.finish(false); return }
                        transfer.send(header(quotaMagic, bytes.count) + bytes) { transfer.finish(true) }
                    }
                }
            } else {
                transfer.receive(length) { data in
                    guard let options = String(data: data, encoding: .utf8) else { transfer.finish(false); return }
                    self.receiveSnapshot(transfer, id: id, options: options)
                }
            }
        }
    }

    private func receiveSnapshot(_ transfer: Transfer, id: UUID, options: String) {
        transfer.receive(8) { frame in
            let length = frameLength(frame)
            guard frame.prefix(4) == magic, (1...limit).contains(length),
                  self.snapshotID == nil, !self.applying else { transfer.finish(false); return }
            self.snapshotID = id
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            guard FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600]),
                  let handle = try? FileHandle(forWritingTo: file) else { transfer.finish(false); return }
            self.receiveFile(transfer, length, file, handle, options)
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

    private func receiveFile(_ transfer: Transfer, _ remaining: Int, _ file: URL, _ handle: FileHandle, _ options: String) {
        // The receive closure owns the file until the last chunk or a cancelled connection.
        let temp = TempFile(file, handle)
        func read(_ left: Int) {
            transfer.receive(min(left, 65536)) { data in
                do {
                    try temp.handle.write(contentsOf: data)
                    if left > data.count { read(left - data.count); return }
                    try temp.handle.close()
                    self.applying = true
                    self.apply(temp.url.path, options, transfer.peerVersion) { reply in
                        queue.async {
                            withExtendedLifetime(temp) {}
                            self.applying = false
                            guard let reply, transfer.active else { transfer.finish(false); return }
                            transfer.send(Data(reply.rawValue.utf8)) { transfer.finish(true) }
                        }
                    }
                } catch { transfer.finish(false) }
            }
        }
        read(remaining)
    }

    static func preview(host: String, port: UInt16, secret: String, version: String, syncVersion: String,
                        completion: @escaping (SnapshotReply?, SyncVersion?, String?) -> Void) {
        var reading: String?
        withPeer(host: host, port: port, secret: secret, version: SyncVersion(app: version, sync: syncVersion), completion: { result, peer in
            completion(result, peer, reading)
        }) { transfer, finish in
            transfer.send(header(quotaMagic, 0)) {
                transfer.receive(8) { frame in
                    let size = frameLength(frame)
                    guard frame.prefix(4) == quotaMagic, (1...quotaLimit).contains(size) else { finish(.quotaUnavailable); return }
                    transfer.receive(size) { data in
                        reading = String(data: data, encoding: .utf8)
                        finish(reading == nil ? .quotaUnavailable : .applied)
                    }
                }
            }
        }
    }

    static func changeQuota(host: String, port: UInt16, secret: String, version: String, syncVersion: String, options: String,
                            completion: @escaping (SnapshotReply?, SyncVersion?) -> Void) {
        withPeer(host: host, port: port, secret: secret, version: SyncVersion(app: version, sync: syncVersion), completion: completion) { transfer, finish in
            let bytes = Data(options.utf8)
            guard (1...quotaLimit).contains(bytes.count) else { finish(.invalidSnapshot); return }
            transfer.send(header(editQuotaMagic, bytes.count) + bytes) {
                transfer.receive(2) { finish(SnapshotReply(rawValue: String(decoding: $0, as: UTF8.self))) }
            }
        }
    }

    static func push(host: String, port: UInt16, secret: String, path: String, version: String, syncVersion: String, options: String,
                     completion: @escaping (SnapshotReply?, SyncVersion?) -> Void) {
        withPeer(host: host, port: port, secret: secret, version: SyncVersion(app: version, sync: syncVersion), completion: completion) { transfer, finish in
            let choices = Data(options.utf8)
            guard (1...quotaLimit).contains(choices.count),
                  let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped),
                  (1...limit).contains(data.count) else { finish(.invalidSnapshot); return }
            transfer.send(header(quotaMagic, choices.count) + choices + header(magic, data.count)) {
                transfer.send(data) {
                    transfer.receive(2) { finish(SnapshotReply(rawValue: String(decoding: $0, as: UTF8.self))) }
                }
            }
        }
    }

    private static func withPeer(host: String, port: UInt16, secret: String, version: SyncVersion,
                                 completion: @escaping (SnapshotReply?, SyncVersion?) -> Void,
                                 onMatch: @escaping (Transfer, @escaping (SnapshotReply?) -> Void) -> Void) {
        queue.async {
            guard version.valid, let port = NWEndpoint.Port(rawValue: port), port.rawValue > 0,
                  secret.utf8.count >= 16 else { completion(nil, nil); return }
            var peerVersion: SyncVersion?
            var reply: SnapshotReply?
            let transfer = Transfer(NWConnection(host: NWEndpoint.Host(host), port: port, using: parameters(secret))) { _ in
                completion(reply, peerVersion)
            }
            transfer.start {
                reply = .versionUnavailable
                transfer.send(transfer.hello(version)) {
                    transfer.receive(8) { frame in
                        let length = frameLength(frame)
                        guard frame.prefix(4) == magic, (1...transfer.helloLimit).contains(length) else { transfer.finish(false); return }
                        transfer.receive(length) { bytes in
                            guard let peer = transfer.decodeHello(bytes) else { transfer.finish(false); return }
                            peerVersion = peer
                            guard peer.sync == version.sync else { reply = .versionMismatch; transfer.finish(true); return }
                            reply = nil
                            onMatch(transfer) { result in
                                reply = result
                                transfer.finish(result != nil)
                            }
                        }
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
