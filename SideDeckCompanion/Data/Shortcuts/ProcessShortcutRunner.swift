import Foundation

final class ProcessShortcutRunner: ShortcutRunning, @unchecked Sendable {
    func availableShortcutNames() async throws -> [String] {
        let output = try await runShortcuts(arguments: ["list"])
        return output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    func runShortcut(named name: String) async throws {
        _ = try await runShortcuts(arguments: ["run", name])
    }

    private func runShortcuts(arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = arguments

            let stdout = Pipe()
            let stderr = Pipe()
            process.standardOutput = stdout
            process.standardError = stderr

            process.terminationHandler = { process in
                let output = String(data: stdout.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                let error = String(data: stderr.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                if process.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    let message = error.trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(
                        throwing: ActionError.shortcutFailed(
                            message.isEmpty ? "shortcuts exited with \(process.terminationStatus)." : message
                        )
                    )
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: ActionError.shortcutFailed(error.localizedDescription))
            }
        }
    }
}
