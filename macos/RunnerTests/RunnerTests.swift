import Foundation
import XCTest
@testable import FlClash

private let receiverBuild = "0.9.6+2026120601"
private let syncVersion = "1.0"
private let choices = #"{"limit":0,"reset":true}"#

final class RunnerTests: XCTestCase {
    func testUsageQueryRequiresReceiverSecretAndNeverAppliesSettings() throws {
        let secret = UUID().uuidString
        let port = UInt16.random(in: 49152...65535)
        let ready = expectation(description: "usage receiver ready")
        let query = #"{"byApp":false,"search":"office","page":2}"#
        let page = #"[{"app":"Browser","up":42,"down":100}]"#
        var queries = 0
        let sync = InstanceSync(interfaceName: "lo0", status: {
            if $0 == "ready" { ready.fulfill() }
        }, apply: { _, _, _, done in XCTFail("usage query applied settings"); done(nil) }, readUsage: { request, done in
            XCTAssertEqual(request, query)
            queries += 1
            done(page)
        })
        sync.configure(port: port, secret: secret, version: receiverBuild, syncVersion: syncVersion)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [ready], timeout: 5)
        for (key, expected) in [(UUID().uuidString, nil as String?), (secret, page)] {
            let done = expectation(description: "usage response")
            InstanceSync.queryUsage(host: "127.0.0.1", port: port, secret: key, query: query) {
                XCTAssertEqual($0, expected)
                done.fulfill()
            }
            wait(for: [done], timeout: 15)
        }
        XCTAssertEqual(queries, 1)
    }

    func testQuotaPreviewReadsOnlyAfterAuthenticationAndVersionMatch() {
        let port = UInt16.random(in: 49152...65535)
        let secret = UUID().uuidString
        let ready = expectation(description: "ready")
        let reading = #"{"used":17,"limit":100}"#
        var reads = 0
        let sync = InstanceSync(interfaceName: "lo0", status: { if $0 == "ready" { ready.fulfill() } },
                                apply: { _, _, _, done in XCTFail("preview applied settings"); done(nil) },
                                readQuota: { done in
            reads += 1
            done(reads == 1 ? reading : nil)
        })
        sync.configure(port: port, secret: secret, version: receiverBuild, syncVersion: syncVersion)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [ready], timeout: 5)
        let cases: [(String, String, String, SnapshotReply?, String?)] = [
            (UUID().uuidString, receiverBuild, syncVersion, nil, nil), (secret, receiverBuild, "2.0", .versionMismatch, nil),
            (secret, "7.0+3", syncVersion, .applied, reading), (secret, receiverBuild, syncVersion, .quotaUnavailable, nil),
        ]
        for (key, version, protocolVersion, status, value) in cases {
            let done = expectation(description: "preview completed")
            InstanceSync.preview(host: "127.0.0.1", port: port, secret: key, version: version, syncVersion: protocolVersion) { reply, peer, meter in
                XCTAssertEqual(reply, status)
                XCTAssertEqual(peer?.app, key == secret ? receiverBuild : nil)
                XCTAssertEqual(peer?.sync, key == secret ? syncVersion : nil)
                XCTAssertEqual(meter, value)
                done.fulfill()
            }
            wait(for: [done], timeout: 15)
        }
        XCTAssertEqual(reads, 2)
    }

    func testDirectQuotaRequiresAuthAndProtocolAndNeverAppliesASnapshot() {
        let port = UInt16.random(in: 49152...65535), secret = UUID().uuidString
        let ready = expectation(description: "ready")
        var changes = [String]()
        let sync = InstanceSync(interfaceName: "lo0", status: { if $0 == "ready" { ready.fulfill() } },
            apply: { _, _, _, _ in XCTFail("quota edit tried to apply a snapshot") }, editQuota: { options, done in
                changes.append(options)
                done(.applied)
            })
        sync.configure(port: port, secret: secret, version: receiverBuild, syncVersion: syncVersion)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [ready], timeout: 5)
        let limit = #"{"limit":0,"reset":false}"#, reset = #"{"limit":null,"reset":true}"#
        let cases: [(String,String,String,SnapshotReply?)] = [
          (UUID().uuidString,syncVersion,reset,nil),(secret,"9",limit,.versionMismatch),
          (secret,syncVersion,limit,.applied),(secret,syncVersion,reset,.applied)]
        for (key, proto, options, expected) in cases {
            let done = expectation(description: "quota reply")
            InstanceSync.changeQuota(host: "127.0.0.1", port: port, secret: key, version: "99.3", syncVersion: proto, options: options) { reply, _ in
                XCTAssertEqual(reply, expected); done.fulfill()
            }
            wait(for: [done], timeout: 15)
        }
        XCTAssertEqual(changes, [limit, reset])
    }

    func testMissingInterfaceDoesNotOpenTheReceiverOnLoopback() throws {
        let unavailable = expectation(description: "waiting for the configured interface")
        let completed = expectation(description: "connection refused")
        let secret = UUID().uuidString
        let port = UInt16.random(in: 49152...65535)
        let sync = InstanceSync(interfaceName: "flclash-missing", status: {
            if $0 == "unavailable" { unavailable.fulfill() }
        }, apply: { _, _, _, done in XCTFail("unexpected incoming snapshot"); done(nil) })
        sync.configure(port: port, secret: secret, version: receiverBuild, syncVersion: syncVersion)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [unavailable], timeout: 5)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data([1]).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        InstanceSync.push(host: "127.0.0.1", port: port, secret: secret, path: file.path, version: receiverBuild, syncVersion: syncVersion, options: choices) { reply, peer in
            XCTAssertNil(reply)
            XCTAssertNil(peer)
            completed.fulfill()
        }
        wait(for: [completed], timeout: 15)
    }

    func testAuthenticatedPushReportsRejectionFailureAndSuccess() throws {
        let secret = UUID().uuidString
        let port = UInt16.random(in: 49152...65535)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let content = Data(repeating: 0x5A, count: 160_000)
        try content.write(to: file)
        let ready = expectation(description: "bound to loopback")
        let replies: [SnapshotReply?] = [.blockLocalDestinationsRequired, .invalidSnapshot, .failed, nil, .applied]
        let mismatch = expectation(description: "receiver sees the sender version")
        var nextReply = replies.makeIterator()
        var applies = 0
        let sync = InstanceSync(interfaceName: "lo0", status: {
            if $0 == "ready" { ready.fulfill() }
        }, versionMismatch: { sender in
            XCTAssertEqual(sender?.app, receiverBuild)
            XCTAssertEqual(sender?.sync, "2.0")
            mismatch.fulfill()
        }, apply: { path, options, sender, done in
            XCTAssertEqual(sender, "7.0+3")
            XCTAssertEqual(options, choices)
            XCTAssertEqual(try? Data(contentsOf: URL(fileURLWithPath: path)), content)
            applies += 1
            done(nextReply.next() ?? nil)
        })
        sync.configure(port: port, secret: secret, version: receiverBuild, syncVersion: syncVersion)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [ready], timeout: 5)
        let pushes: [(String, String, String, SnapshotReply?)] = [(UUID().uuidString, receiverBuild, syncVersion, nil), (secret, receiverBuild, "2.0", .versionMismatch)]
            + replies.map { (secret, "7.0+3", syncVersion, $0) }
        for (key, sender, protocolVersion, expected) in pushes {
            let finished = expectation(description: "push completed")
            InstanceSync.push(host: "127.0.0.1", port: port, secret: key, path: file.path, version: sender, syncVersion: protocolVersion, options: choices) { reply, peer in
                XCTAssertEqual(reply, expected)
                XCTAssertEqual(peer?.app, key == secret ? receiverBuild : nil)
                XCTAssertEqual(peer?.sync, key == secret ? syncVersion : nil)
                finished.fulfill()
            }
            wait(for: [finished], timeout: 15)
        }
        wait(for: [mismatch], timeout: 1)
        XCTAssertEqual(applies, replies.count)
    }
}
