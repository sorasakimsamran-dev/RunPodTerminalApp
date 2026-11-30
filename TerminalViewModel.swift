import Foundation
import SwiftUI
import Combine

struct LogEntry: Identifiable {
    let id = UUID()
    let prefix: String
    let text: String
    let isUser: Bool
}

@MainActor
class TerminalViewModel: ObservableObject {
    @AppStorage("serverURL") var serverURL: String = ""
    @AppStorage("authToken") var authToken: String = "123456"
    @Published var logs: [LogEntry] = [
        LogEntry(prefix: "SYS", text: "AI Terminal Ready. Tap gear icon to set RunPod URL.", isUser: false)
    ]
    @Published var isLoading = false

    func sendText(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        logs.append(LogEntry(prefix: "YOU", text: text, isUser: true))
        Task { await postJSON(endpoint: "/api/send", payload: ["text": text]) }
    }

    func uploadFile(url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url) else {
            logs.append(LogEntry(prefix: "ERR", text: "Cannot read selected file.", isUser: false))
            return
        }
        let fn = url.lastPathComponent
        logs.append(LogEntry(prefix: "UPL", text: "Uploading \(fn) (\(data.count) bytes)...", isUser: true))
        Task {
            await postJSON(endpoint: "/api/upload", payload: ["filename": fn, "data": data.base64EncodedString()])
        }
    }

    private func postJSON(endpoint: String, payload: [String: String]) async {
        let base = serverURL
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        guard !base.isEmpty, let url = URL(string: base + endpoint) else {
            logs.append(LogEntry(prefix: "ERR", text: "Invalid Server URL in Settings.", isUser: false))
            return
        }
        isLoading = true
        defer { isLoading = false }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 300
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(authToken, forHTTPHeaderField: "X-Token")
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let reply = obj["reply"] as? String {
                logs.append(LogEntry(prefix: "AI", text: reply, isUser: false))
            } else {
                logs.append(LogEntry(prefix: "RAW", text: String(data: data, encoding: .utf8) ?? "Empty response", isUser: false))
            }
        } catch {
            logs.append(LogEntry(prefix: "ERR", text: error.localizedDescription, isUser: false))
        }
    }

    func clearLogs() {
        logs.removeAll()
    }
}
