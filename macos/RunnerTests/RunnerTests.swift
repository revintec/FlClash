import Foundation
import XCTest
@testable import FlClash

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
        }, apply: { _, done in XCTFail("usage query applied settings"); done(false) }, readUsage: { request, done in
            XCTAssertEqual(request, query)
            queries += 1
            done(page)
        })
        sync.configure(port: port, secret: secret)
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

    func testMissingInterfaceDoesNotOpenTheReceiverOnLoopback() throws {
        let unavailable = expectation(description: "waiting for the configured interface")
        let completed = expectation(description: "connection refused")
        let secret = UUID().uuidString
        let port = UInt16.random(in: 49152...65535)
        let sync = InstanceSync(interfaceName: "flclash-missing", status: {
            if $0 == "unavailable" { unavailable.fulfill() }
        }, apply: { _, done in XCTFail("unexpected incoming snapshot"); done(false) })
        sync.configure(port: port, secret: secret)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [unavailable], timeout: 5)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data([1]).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        InstanceSync.push(host: "127.0.0.1", port: port, secret: secret, path: file.path) {
            XCTAssertFalse($0)
            completed.fulfill()
        }
        wait(for: [completed], timeout: 15)
    }

    func testPushRequiresTheCurrentSecretAndAnAppliedSnapshot() throws {
        let secret = UUID().uuidString
        let port = UInt16.random(in: 49152...65535)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let content = Data(repeating: 0x5A, count: 160_000)
        try content.write(to: file)
        let ready = expectation(description: "bound to loopback")
        var applies = 0
        let sync = InstanceSync(interfaceName: "lo0", status: {
            if $0 == "ready" { ready.fulfill() }
        }, apply: { path, done in
            XCTAssertEqual(try? Data(contentsOf: URL(fileURLWithPath: path)), content)
            applies += 1
            done(applies == 1)
        })
        sync.configure(port: port, secret: secret)
        defer { sync.configure(port: nil, secret: "") }
        wait(for: [ready], timeout: 5)
        for (key, expected) in [(secret, true), (UUID().uuidString, false), (secret, false)] {
            let finished = expectation(description: "push completed")
            InstanceSync.push(host: "127.0.0.1", port: port, secret: key, path: file.path) {
                XCTAssertEqual($0, expected)
                finished.fulfill()
            }
            wait(for: [finished], timeout: 15)
        }
        XCTAssertEqual(applies, 2)
    }
}
