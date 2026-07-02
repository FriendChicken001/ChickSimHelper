import Foundation

enum ADBError: Error, LocalizedError {
    case notFound
    case nonZeroExit(Int32, String)

    var errorDescription: String? {
        switch self {
        case .notFound:             return "adb not found. Install via: brew install android-platform-tools"
        case .nonZeroExit(_, let o): return "adb error: \(o)"
        }
    }
}

struct ADBRunner {
    static var adbPath: String {
        let candidates = [
            "/opt/homebrew/bin/adb",
            "/usr/local/bin/adb",
            (ProcessInfo.processInfo.environment["ANDROID_HOME"] ?? "") + "/platform-tools/adb",
            (ProcessInfo.processInfo.environment["HOME"] ?? "") + "/Library/Android/sdk/platform-tools/adb",
        ]
        return candidates.first { FileManager.default.fileExists(atPath: $0) } ?? "adb"
    }

    static func run(_ args: [String], serial: String? = nil) async throws -> String {
        let path = adbPath
        guard FileManager.default.fileExists(atPath: path) || path == "adb" else {
            throw ADBError.notFound
        }
        return try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global().async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: path)
                var fullArgs: [String] = []
                if let s = serial { fullArgs += ["-s", s] }
                fullArgs += args
                proc.arguments = fullArgs

                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError  = pipe
                do {
                    try proc.run()
                    proc.waitUntilExit()
                    let data   = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8) ?? ""
                    if proc.terminationStatus == 0 {
                        cont.resume(returning: output)
                    } else {
                        cont.resume(throwing: ADBError.nonZeroExit(proc.terminationStatus, output))
                    }
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }
}
