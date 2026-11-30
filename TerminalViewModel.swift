<![CDATA[""" 
import Foundation
import SwiftUI

class TerminalViewModel: ObservableObject {
    @Published var terminalOutput = ""
    @AppStorage("serverURL") var serverURL = "http://127.0.0.1:8888"
    @AppStorage("authToken") var authToken = "123456"
    
    private let session = URLSession.shared
    
    init() {
        appendOutput("AI Terminal App")
        appendOutput("Server URL: \(serverURL)")
        appendOutput("Token: \(authToken)")
    }
    
    func loadSettings() {
        // Settings are loaded via @AppStorage
    }
    
    func appendOutput(_ text: String) {
        DispatchQueue.main.async {
            self.terminalOutput += "\(text)\n"
        }
    }
    
    func clearOutput() {
        terminalOutput = ""
    }
    
    func executeCommand(_ command: String) {
        appendOutput("$ \(command)")
        
        if command.hasPrefix("!") {
            let actualCommand = String(command.dropFirst())
            runBashCommand(actualCommand)
        } else {
            sendToOllama(command)
        }
    }
    
    private func runBashCommand(_ command: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = ["-c", command]
        
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        
        task.standardOutput = outputPipe
        task.standardError = errorPipe
        
        do {
            try task.run()
            task.waitUntilExit()
            
            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            
            if let outputString = String(data: outputData, encoding: .utf8) {
                appendOutput(outputString)
            }
            if let errorString = String(data: errorData, encoding: .utf8) {
                appendOutput("Error: \(errorString)")
            }
        } catch {
            appendOutput("Error running command: \(error)")
        }
    }
    
    private func sendToOllama(_ text: String) {
        guard let url = URL(string: "\(serverURL)/api/send") else {
            appendOutput("Invalid server URL")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(authToken, forHTTPHeaderField: "X-Token")
        
        let body = ["text": text]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        let task = session.dataTask(with: request) { data, response, error in
            if let error = error {
                DispatchQueue.main.async {
                    self.appendOutput("Error: \(error)")
                }
                return
            }
            
            if let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let reply = json["reply"] as? String {
                DispatchQueue.main.async {
                    self.appendOutput(reply)
                }
            } else {
                DispatchQueue.main.async {
                    self.appendOutput("No response from Ollama")
                }
            }
        }
        
        task.resume()
    }
    
    func uploadFile(_ fileURL: URL) {
        guard let url = URL(string: "\(serverURL)/api/upload") else {
            appendOutput("Invalid server URL")
            return
        }
        
        // Read file data
        do {
            let fileData = try Data(contentsOf: fileURL)
            let base64String = fileData.base64EncodedString()
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue(authToken, forHTTPHeaderField: "X-Token")
            
            let body = [
                "filename": fileURL.lastPathComponent,
                "data": base64String
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let task = session.dataTask(with: request) { data, response, error in
                if let error = error {
                    DispatchQueue.main.async {
                        self.appendOutput("Upload error: \(error)")
                    }
                    return
                }
                
                DispatchQueue.main.async {
                    self.appendOutput("File uploaded successfully")
                }
            }
            
            task.resume()
        } catch {
            appendOutput("Error reading file: \(error)")
        }
    }
}]]>