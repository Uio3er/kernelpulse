import SwiftUI

struct ContentView: View {
    @State private var st = KernelBridge.fetchStats()
    @State private var history: [Double] = Array(repeating: 0, count: 20)
    @State private var benchMs = 0.0
    @State private var busyBench = false
    @State private var ports: [Int] = []
    @State private var hosts: [String] = []
    @State private var busyNet = false
    @State private var speedMbps = 0.0
    @State private var busySpeed = false

    let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    private var thermalText: (String, Color) {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return ("Норма", .green)
        case .fair: return ("Тёплый", .yellow)
        case .serious: return ("Горячий", .orange)
        case .critical: return ("Перегрев!", .red)
        @unknown default: return ("Норма", .green)
        }
    }

    private var uptimeString: String {
        let sec = Int(st.uptimeSeconds)
        let d = sec / 86400
        let h = (sec % 86400) / 3600
        let m = (sec % 3600) / 60
        return d > 0 ? "\(d)д \(h)ч \(m)м" : "\(h)ч \(m)м"
    }

    var body: some View {
        NavigationView {
            List {
                Section("Ядро XNU · \(st.modelCode) (iOS \(st.osVersion))") {
                    HStack {
                        Text("Нагрузка CPU")
                        Spacer()
                        Text(String(format: "%.1f%%", st.cpuUsage)).bold().foregroundColor(.blue)
                    }
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(0..<history.count, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.blue.opacity(0.8))
                                .frame(height: max(4, CGFloat(history[i]) * 0.45))
                        }
                    }.frame(height: 46)

                    HStack {
                        Text("Оперативная память")
                        Spacer()
                        Text(String(format: "%.0f / %.0f МБ", st.ramUsedMB, st.ramTotalMB))
                    }
                    HStack {
                        Text("Аптайм без перезагрузки")
                        Spacer()
                        Text(uptimeString).foregroundColor(.mint)
                    }
                    HStack {
                        Text("Нагрев процессора")
                        Spacer()
                        Text(thermalText.0).bold().foregroundColor(thermalText.1)
                    }
                }

                Section("Сеть & SpeedTest") {
                    HStack { Text("Wi-Fi (en0)"); Spacer(); Text(st.wifiIP).foregroundColor(.green) }
                    HStack { Text("VPN (\(st.vpnInterface))"); Spacer(); Text(st.vpnIP).foregroundColor(st.vpnActive ? .green : .secondary) }
                    HStack {
                        Text("Пинг до 1.1.1.1")
                        Spacer()
                        Text(st.pingMs > 0 ? String(format: "%.0f мс", st.pingMs) : "Офлайн").foregroundColor(.orange)
                    }
                    Button(busySpeed ? "Замер скорости..." : "Запустить SpeedTest") {
                        runSpeedTest()
                    }.disabled(busySpeed)
                    if speedMbps > 0 {
                        HStack {
                            Text("Скорость скачивания")
                            Spacer()
                            Text(String(format: "%.1f Мбит/с", speedMbps)).bold().foregroundColor(.green)
                        }
                    }
                }

                Section("LAN-радар Wi-Fi сети (C)") {
                    Button(busyNet ? "Сканирую подсеть..." : "Найти устройства в Wi-Fi") {
                        busyNet = true
                        Task.detached {
                            let found = KernelBridge.scanLocalNetwork()
                            await MainActor.run { hosts = found; busyNet = false }
                        }
                    }.disabled(busyNet)
                    ForEach(hosts, id: \.self) { h in
                        Text(h).font(.system(.caption, design: .monospaced))
                    }
                }

                Section("Бенчмарк & Порты (ObjC++)") {
                    Button(busyBench ? "Тест 25M циклов..." : "C-тест CPU (\(st.cpuCores) яд.)") {
                        busyBench = true
                        Task.detached {
                            let ms = KernelBridge.runCPUBenchmark()
                            await MainActor.run { benchMs = ms; busyBench = false }
                        }
                    }.disabled(busyBench)
                    if benchMs > 0 {
                        HStack { Text("Результат CPU"); Spacer(); Text(String(format: "%.1f мс", benchMs)).bold().foregroundColor(.orange) }
                    }

                    Button("Сканер локальных портов") {
                        ports = KernelBridge.scanLocalPorts().map { $0.intValue }
                    }
                    if !ports.isEmpty {
                        Text("Открытые порты: " + ports.map(String.init).joined(separator: ", "))
                            .font(.caption).foregroundColor(.green)
                    }
                }
            }
            .navigationTitle("KernelPulse v1.3")
            .onReceive(timer) { _ in
                st = KernelBridge.fetchStats()
                history.removeFirst()
                history.append(min(100, st.cpuUsage))
            }
        }
    }

    private func runSpeedTest() {
        guard let url = URL(string: "https://cloudflare.com") else { return }
        busySpeed = true
        let t0 = CFAbsoluteTimeGetCurrent()
        URLSession.shared.dataTask(with: url) { data, _, _ in
            let dt = CFAbsoluteTimeGetCurrent() - t0
            DispatchQueue.main.async {
                if let bytes = data?.count, bytes > 0, dt > 0 {
                    speedMbps = (Double(bytes) * 8.0) / (dt * 1_000_000.0)
                }
                busySpeed = false
            }
        }.resume()
    }
}
