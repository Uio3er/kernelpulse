import SwiftUI

struct StatRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
                .font(.system(.body, design: .monospaced))
        }
    }
}

struct ContentView: View {
    @State private var snap: SystemSnapshot = KernelBridge.captureSnapshot()
    @State private var singleCoreMs: Double?
    @State private var multiCoreMs: Double?
    @State private var diskSpeedMBs: Double?
    @State private var activeTest: String?
    
    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    var body: some View {
        NavigationView {
            List {
                Section("Ядро Darwin / Железо") {
                    StatRow(title: "Модель платы", value: snap.machineArch)
                    StatRow(title: "Версия ядра XNU", value: snap.kernelVersion)
                    StatRow(title: "Ядра / Потоки", value: "\(snap.cpuCores) ядер / \(snap.activeThreads) пот.")
                    StatRow(title: "Без перезагрузки", value: snap.uptimeFormatted)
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
                
                Section("Сеть и интерфейсы (BSD Sockets)") {
                    StatRow(title: "Wi-Fi IP (en0)", value: snap.wifiIP)
                    StatRow(title: "Сотовый IP (pdp_ip)", value: snap.cellIP)
                    StatRow(title: "Получено (RX)", value: String(format: "%.1f МБ", snap.rxMegabytes))
                    StatRow(title: "Отправлено (TX)", value: String(format: "%.1f МБ", snap.txMegabytes))
                }
                
                Section("Аппаратные стресс-тесты (C / C++)") {
                    Button(action: runSingleCore) {
                        HStack {
                            Text(activeTest == "single" ? "Тест 1 ядра..." : "C++ Тест 1 ядра (25M)")
                            Spacer()
                            if let ms = singleCoreMs {
                                Text(String(format: "%.1f мс", ms))
                                    .foregroundColor(.green)
                                    .fontWeight(.bold)
                            }
                        }
                    }
                    .disabled(activeTest != nil)
                    
                    Button(action: runMultiCore) {
                        HStack {
                            Text(activeTest == "multi" ? "Нагрузка всех \(snap.cpuCores) ядер..." : "C++ Тест всех \(snap.cpuCores) ядер")
                            Spacer()
                            if let ms = multiCoreMs {
                                Text(String(format: "%.1f мс", ms))
                                    .foregroundColor(.orange)
                                    .fontWeight(.bold)
                            }
                        }
                    }
                    .disabled(activeTest != nil)
                    
                    Button(action: runDiskTest) {
                        HStack {
                            Text(activeTest == "disk" ? "Запись/чтение 64 МБ..." : "C Тест скорости NVMe диска")
                            Spacer()
                            if let speed = diskSpeedMBs {
                                Text(String(format: "%.0f МБ/с", speed))
                                    .foregroundColor(.blue)
                                    .fontWeight(.bold)
                            }
                        }
                    }
                    .disabled(activeTest != nil)
                }
                
                Section("Библиотеки в памяти (dyld)") {
                    ForEach(snap.loadedDylibs, id: \.self) { lib in
                        Text(lib)
                            .font(.system(.caption, design: .monospaced))
                    }
                }
            }
            .navigationTitle("KernelPulse v1.1")
            .onReceive(timer) { _ in
                snap = KernelBridge.captureSnapshot()
            }
        }
    }
    
    private func runSingleCore() {
        activeTest = "single"
        DispatchQueue.global(qos: .userInitiated).async {
            let res = KernelBridge.runCPUBenchmark()
            DispatchQueue.main.async {
                singleCoreMs = res
                activeTest = nil
            }
        }
    }
    
    private func runMultiCore() {
        activeTest = "multi"
        let cores = snap.cpuCores
        DispatchQueue.global(qos: .userInitiated).async {
            let res = KernelBridge.runMultiCoreBenchmark(cores)
            DispatchQueue.main.async {
                multiCoreMs = res
                activeTest = nil
            }
        }
    }
    
    private func runDiskTest() {
        activeTest = "disk"
        DispatchQueue.global(qos: .userInitiated).async {
            let res = KernelBridge.runDiskBenchmark()
            DispatchQueue.main.async {
                diskSpeedMBs = res
                activeTest = nil
            }
        }
    }
}
