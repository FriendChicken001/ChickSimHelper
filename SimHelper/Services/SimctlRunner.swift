import Foundation

enum SimctlError: Error, LocalizedError {
    case nonZeroExit(Int32, String)

    var errorDescription: String? {
        switch self {
        case .nonZeroExit(let code, let output):
            return "simctl exited \(code): \(output)"
        }
    }
}

struct SimctlRunner {
    static func run(_ args: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global().async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
                proc.arguments = ["simctl"] + args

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
                        cont.resume(throwing: SimctlError.nonZeroExit(proc.terminationStatus, output))
                    }
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }
}
