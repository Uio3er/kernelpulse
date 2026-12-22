import SwiftUI

struct StatRow: View {
    let title: String
    let value: String
    var valueColor: Color = .secondary
    
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(valueColor)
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
    
    @State private var targetIP: String = "192.168.53.12"
    @State private var scanResults: [String] = []
    @State private var isScanning: Bool = false
    
    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    private var thermalColor: Color {
        switch snap.thermalLevel {
        case 0: return .green
        case 1: return .yellow
        case 2: return .orange
        default: return .red
        }
    }
    
    var body: some View {
        NavigationView {
            List {
                Section("Нагрев корпуса и питание") {
                    HStack {
                        Image(systemName: snap.thermalLevel >= 2 ? "flame.fill" : "thermometer.medium")
                            .foregroundColor(thermalColor)
                        Text("Температура ядра")
                        Spacer()
                        Text(snap.thermalStateText)
                            .foregroundColor(thermalColor)
                            .fontWeight(.semibold)
                    }
                    StatRow(
                        title: "Заряд батареи",
                        value: snap.batteryPercent >= 0 ? "\(snap.batteryPercent)% (\(snap.batteryStateText))" : snap.batteryStateText
                    )
                    StatRow(
                        title: "Энергосбережение",
                        value: snap.isLowPowerMode ? "Включено" : "Выключено",
                        valueColor: snap.isLowPowerMode ? .yellow : .secondary
                    )
                }
                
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
                
                Section("Сканер портов по Wi-Fi (Objective-C++)") {
                    HStack {
                        Text("IP устройства")
                        Spacer()
                        TextField("192.168.x.x", text: $targetIP)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                            .font(.system(.body, design: .monospaced))
                    }
                    
                    Button(action: runPortScan) {
                        HStack {
                            Text(isScanning ? "Сканирование портов..." : "Сканировать порты устройства")
                            Spacer()
                            if isScanning {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isScanning || targetIP.isEmpty)
                    
                    ForEach(scanResults, id: \.self) { line in
                        Text(line)
                            .font(.system(.footnote, design: .monospaced))
                    }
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
            .navigationTitle("KernelPulse v1.3")
            .onReceive(timer) { _ in
                snap = KernelBridge.captureSnapshot()
            }
        }
    }
    
    private func runPortScan() {
        isScanning = true
        scanResults = []
        let ip = targetIP.trimmingCharacters(in: .whitespacesAndNewlines)
        DispatchQueue.global(qos: .userInitiated).async {
            let found = PortScanner.scanHost(ip)
            DispatchQueue.main.async {
                scanResults = found
                isScanning = false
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
