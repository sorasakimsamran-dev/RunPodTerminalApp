import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var vm = TerminalViewModel()
    @State private var input = ""
    @State private var showSettings = false
    @State private var showPicker = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(vm.logs) { item in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("[\(item.prefix)]")
                                        .font(.system(.caption2, design: .monospaced).bold())
                                        .foregroundColor(item.isUser ? .cyan : .green)
                                    Text(item.text)
                                        .font(.system(.footnote, design: .monospaced))
                                        .foregroundColor(.white)
                                        .textSelection(.enabled)
                                }
                                .id(item.id)
                            }
                            if vm.isLoading {
                                ProgressView()
                                    .tint(.green)
                                    .padding(.top, 4)
                            }
                        }
                        .padding(12)
                    }
                    .onChange(of: vm.logs.count) { _ in
                        if let last = vm.logs.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button("!ls -la") { vm.sendText("!ls -la") }
                        Button("!ls uploads") { vm.sendText("!ls -la uploads") }
                        Button("Analyze Uploads") { vm.sendText("ช่วยตรวจสอบไฟล์ล่าสุดในโฟลเดอร์ uploads แล้วสรุปให้หน่อย") }
                        Button("Clear") { vm.clearLogs() }
                    }
                    .font(.system(.caption, design: .monospaced))
                    .buttonStyle(.bordered)
                    .tint(.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .background(Color(white: 0.1))

                HStack(spacing: 8) {
                    Button { showPicker = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.green)
                    }
                    TextField("พิมพ์คำสั่ง AI หรือ !bash ...", text: $input)
                        .font(.system(.subheadline, design: .monospaced))
                        .padding(8)
                        .background(Color(white: 0.15))
                        .cornerRadius(8)
                        .submitLabel(.send)
                        .onSubmit { send() }
                    Button(action: send) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundColor(.cyan)
                    }
                }
                .padding(10)
                .background(Color.black)
            }
            .background(Color.black)
            .navigationTitle("AI Terminal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .foregroundColor(.green)
                }
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    Form {
                        Section("RunPod Bridge Connection") {
                            TextField("Server URL (https://...)", text: $vm.serverURL)
                                .keyboardType(.URL)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                            SecureField("Auth Token", text: $vm.authToken)
                        }
                    }
                    .navigationTitle("Settings")
                    .toolbar {
                        Button("Done") { showSettings = false }
                    }
                }
            }
            .fileImporter(isPresented: $showPicker, allowedContentTypes: [.item]) { res in
                if case .success(let url) = res {
                    vm.uploadFile(url: url)
                }
            }
        }
    }

    private func send() {
        let t = input
        input = ""
        vm.sendText(t)
    }
}
