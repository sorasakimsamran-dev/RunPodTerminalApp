<![CDATA[""" 
import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TerminalViewModel()
    @State private var selectedFile: URL?
    @State private var showFileImporter = false
    @State private var showSettings = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Terminal display area
            ScrollView(.vertical, showsIndicators: true) {
                Text(viewModel.terminalOutput)
                    .font(.system(size: 14, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black)
            }
            .frame(maxHeight: .infinity)
            
            // Command input
            HStack {
                Button("Clear") {
                    viewModel.clearOutput()
                }
                .padding(.horizontal)
                
                Spacer()
                
                Button("!ls -la") {
                    viewModel.executeCommand("ls -la")
                }
                .padding(.horizontal)
                
                Button("!ls -la uploads") {
                    viewModel.executeCommand("ls -la uploads")
                }
                .padding(.horizontal)
                
                Button("File") {
                    showFileImporter = true
                }
                .padding(.horizontal)
                
                Button("⚙️") {
                    showSettings = true
                }
                .padding(.horizontal)
            }
            .padding()
            .background(Color.gray.opacity(0.2))
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.item]) { result in
            switch result {
            case .success(let url):
                viewModel.uploadFile(url)
            case .failure(let error):
                viewModel.appendOutput("Error selecting file: \(error)")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(viewModel: viewModel)
        }
        .onAppear {
            viewModel.loadSettings()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}]]>