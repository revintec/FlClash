import FlutterMacOS
import Security

final class InstanceSyncChannel {
    private let channel: FlutterMethodChannel
    private lazy var sync = InstanceSync(status: { [weak self] value in
        DispatchQueue.main.async { self?.channel.invokeMethod("status", arguments: value) }
    }, versionMismatch: { [weak self] sender in
        DispatchQueue.main.async { self?.channel.invokeMethod("versionMismatch", arguments: sender.map { ["version": $0.app, "syncVersion": $0.sync] }) }
    }, apply: { [weak self] path, options, sender, done in
        DispatchQueue.main.async {
            guard let self else { done(nil); return }
            self.channel.invokeMethod("apply", arguments: ["path": path, "options": options, "sender": sender].compactMapValues { $0 }) { value in
                done((value as? String).flatMap(SnapshotReply.init(rawValue:)))
            }
        }
    }, readQuota: { [weak self] done in
        DispatchQueue.main.async {
            guard let self else { done(nil); return }
            self.channel.invokeMethod("readQuota", arguments: nil) { value in done(value as? String) }
        }
    }, editQuota: { [weak self] options, done in
        DispatchQueue.main.async {
            guard let self else { done(.failed); return }
            self.channel.invokeMethod("editQuota", arguments: options) { result in
                done((result as? String).flatMap(SnapshotReply.init(rawValue:)) ?? .failed)
            }
        }
    }, readUsage: { [weak self] query, done in
        DispatchQueue.main.async {
            guard let self else { done(nil); return }
            self.channel.invokeMethod("readUsage", arguments: query) { value in done(value as? String) }
        }
    })

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: "flclash/instance-sync", binaryMessenger: messenger)
        channel.setMethodCallHandler { [weak self] call, result in self?.handle(call, result) }
    }

    private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        switch call.method {
        case "configure":
            sync.configure(port: (args?["port"] as? Int).flatMap(UInt16.init(exactly:)), secret: args?["secret"] as? String ?? "",
                           version: args?["version"] as? String ?? "", syncVersion: args?["syncVersion"] as? String ?? "")
            result(nil)
        case "preview":
            guard let host = args?["host"] as? String, let number = args?["port"] as? Int,
                  let port = UInt16(exactly: number), let secret = args?["secret"] as? String,
                  let version = args?["version"] as? String, let syncVersion = args?["syncVersion"] as? String else { result(nil); return }
            InstanceSync.preview(host: host, port: port, secret: secret, version: version, syncVersion: syncVersion) { reply, peer, meter in
                DispatchQueue.main.async { result(["code": reply?.rawValue, "version": peer?.app, "syncVersion": peer?.sync, "meter": meter].compactMapValues { $0 }) }
            }
        case "changeQuota":
            guard let host = args?["host"] as? String, let number = args?["port"] as? Int,
                  let port = UInt16(exactly: number), let secret = args?["secret"] as? String,
                  let version = args?["version"] as? String, let syncVersion = args?["syncVersion"] as? String,
                  let options = args?["options"] as? String else { result(nil); return }
            InstanceSync.changeQuota(host: host, port: port, secret: secret, version: version, syncVersion: syncVersion, options: options) { reply, peer in
                DispatchQueue.main.async { result(["code": reply?.rawValue, "version": peer?.app, "syncVersion": peer?.sync].compactMapValues { $0 }) }
            }
        case "push":
            guard let host = args?["host"] as? String, let number = args?["port"] as? Int,
                  let port = UInt16(exactly: number), let secret = args?["secret"] as? String,
                  let path = args?["path"] as? String, let version = args?["version"] as? String,
                  let syncVersion = args?["syncVersion"] as? String, let options = args?["options"] as? String else { result(nil); return }
            InstanceSync.push(host: host, port: port, secret: secret, path: path, version: version, syncVersion: syncVersion, options: options) { reply, peer in
                DispatchQueue.main.async { result(["code": reply?.rawValue, "version": peer?.app, "syncVersion": peer?.sync].compactMapValues { $0 }) }
            }
        case "queryUsage":
            guard let host = args?["host"] as? String, let number = args?["port"] as? Int,
                  let port = UInt16(exactly: number), let secret = args?["secret"] as? String,
                  let query = args?["query"] as? String else { result(nil); return }
            InstanceSync.queryUsage(host: host, port: port, secret: secret, query: query) { page in
                DispatchQueue.main.async { result(page) }
            }
        case "load", "save":
            let value = call.arguments as? String
            let read = call.method == "load"
            DispatchQueue.global(qos: .userInitiated).async {
                let key: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: Bundle.main.bundleIdentifier! + ".instance-sync",
                    kSecAttrAccount as String: "settings",
                ]
                var item: CFTypeRef?
                var code: OSStatus
                if read {
                    code = SecItemCopyMatching(key.merging([kSecReturnData as String: true]) { _, b in b } as CFDictionary, &item)
                } else if let value {
                    let update = [kSecValueData as String: Data(value.utf8)]
                    code = SecItemUpdate(key as CFDictionary, update as CFDictionary)
                    if code == errSecItemNotFound {
                        code = SecItemAdd(key.merging(update) { _, b in b } as CFDictionary, nil)
                    }
                } else { code = errSecParam }
                let output = (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
                DispatchQueue.main.async {
                    if code == errSecSuccess || (read && code == errSecItemNotFound) { result(output) }
                    else { result(FlutterError(code: "keychain", message: SecCopyErrorMessageString(code, nil) as String?, details: nil)) }
                }
            }
        default: result(FlutterMethodNotImplemented)
        }
    }
}
