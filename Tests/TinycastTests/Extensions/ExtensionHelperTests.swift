import Foundation
import Testing

@testable import Tinycast

struct ExtensionHelperTests {
    /// Starts `command` as a command's `spawn` would and returns its pid.
    private func start(_ command: String, with shims: ExtensionNodeShims) throws -> pid_t {
        let spec: [String: Any] = ["command": command, "args": ["30"]]
        let arguments = try JSONSerialization.data(withJSONObject: [spec])
        let json = String(decoding: arguments, as: UTF8.self)
        let answer = shims.perform(api: "proc", method: "start", argsJSON: json)
        let envelope = try JSONSerialization.jsonObject(with: Data(answer.utf8)) as? [String: Any]
        return try #require((envelope?["value"] as? NSNumber)?.int32Value)
    }

    private func collect(_ pid: pid_t) async throws -> Int {
        let result = try await ExtensionAsyncProcess.wait(.number(Double(pid)))
        return try #require(result["status"] as? Int)
    }

    @Test func leavingAViewEndsOnlyItsBundledHelpers() async throws {
        let assets = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: assets) }
        let helper = assets.appendingPathComponent("helper")
        try Data("#!/bin/sh\nexec /bin/sleep \"$1\"\n".utf8).write(to: helper)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)

        let shims = ExtensionNodeShims()
        let bundled = try start(helper.path, with: shims)
        let system = try start("/bin/sleep", with: shims)

        shims.terminateChildren(inside: assets)

        #expect(try await collect(bundled) == Int(SIGTERM))
        #expect(kill(system, 0) == 0)
        kill(system, SIGKILL)
        _ = try await collect(system)
    }
}
