import SwiftUI

struct ContentView: View {
    @State private var snap: SystemSnapshot = KernelBridge.captureSnapshot()
    @State private var benchTimeMs: Double?
    @State private var isBenchmarking = false
    
    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    var body: some View {
        NavigationView {
            List {
                Section("Ядро Darwin / Железо") {
                    LabeledContent("Модель платы", value: snap.machineArch)
                    LabeledContent("Версия ядра XNU", value: snap.kernelVersion)
                    LabeledContent("Ядра процессора", value: "\(snap.cpuCores) ядер")
                }
                
                Section("Оперативная память (Mach VM)") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Занято RAM")
                            Spacer()
                            Text(String(format: "%.0f / %.0f МБ", snap.ramUsedMB, snap.ramTotalMB))
                                .fontWeight(.semibold)
                        }
                        ProgressView(value: min(snap.ramUsedMB, snap.ramTotalMB), total: max(snap.ramTotalMB, 1))
                            .tint(.green)
                        Text(String(format: "Сжато ядром (Compressor): %.0f МБ", snap.ramCompressedMB))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Сетевой трафик (BSD Sockets)") {
                    LabeledContent("Получено (RX)", value: String(format: "%.1f МБ", snap.rxMegabytes))
                    LabeledContent("Отправлено (TX)", value: String(format: "%.1f МБ", snap.txMegabytes))
                }
                
                Section("Стресс-тест процессора (C++)") {
                    Button(action: startBench) {
                        HStack {
                            Text(isBenchmarking ? "Вычисление 25 млн циклов..." : "Запустить C++ бенчмарк CPU")
                            Spacer()
                            if let ms = benchTimeMs {
                                Text(String(format: "%.1f мс", ms))
                                    .foregroundColor(.green)
                                    .fontWeight(.bold)
                            }
                        }
                    }
                    .disabled(isBenchmarking)
                }
                
                Section("Загруженные библиотеки в памяти (dyld)") {
                    ForEach(snap.loadedDylibs, id: \.self) { lib in
                        Text(lib)
                            .font(.system(.caption, design: .monospaced))
                    }
                }
            }
            .navigationTitle("KernelPulse")
            .onReceive(timer) { _ in
                snap = KernelBridge.captureSnapshot()
            }
        }
    }
    
    private func startBench() {
        isBenchmarking = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = KernelBridge.runCPUBenchmark()
            DispatchQueue.main.async {
                benchTimeMs = result
                isBenchmarking = false
            }
        }
    }
}
