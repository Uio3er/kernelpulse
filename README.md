# ⚡ KernelPulse

![Platform](https://shields.io)
![Stack](https://shields.io)
![License](https://shields.io)

**KernelPulse** is a native, low-level system monitor, Darwin/XNU kernel inspector, and hardware benchmark for iPhone. Built with zero third-party dependencies using direct kernel system calls.

---

## 🚀 Features

* **Kernel & Hardware Info (`sysctl`):** Exact board identifier (`hw.machine`), XNU kernel version (`kern.osrelease`), physical CPU cores, live thread count (`task_threads`), and system uptime (`kern.boottime`).
* **Real-Time Memory Monitor (`Mach VM`):** Tracks active/wired RAM usage and memory compressed by the kernel (`compressor_page_count`).
* **Network Scanner (`BSD Sockets`):** Displays local IPv4 addresses for Wi-Fi (`en0`) and Cellular (`pdp_ip`), along with total received (`RX`) and transmitted (`TX`) megabytes.
* **Pure C / C++ Hardware Benchmarks:**
  * Single-core C++ benchmark (25M trigonometric iterations).
  * Multi-core C++ stress test across all physical cores (`std::thread`).
  * Pure C NVMe storage read/write speed benchmark (`fwrite` / `fread`).
* **`dyld` Memory Inspector:** Lists loaded system libraries and frameworks in the current process address space.

---

## 🏗 Architecture

| Language | Modules | Purpose |
| :--- | :--- | :--- |
| **Swift** | `KernelPulseApp.swift`, `ContentView.swift` | SwiftUI interface and real-time telemetry updates |
| **Objective-C** | `KernelBridge.h`, `KernelBridge.m` | System bridge, `dyld` inspection, and device metrics |
| **C** | `MachStats.h`, `MachStats.c` | Low-level `mach`, `sysctl`, `ifaddrs` calls and NVMe disk test |
| **C++** | `CppBench.hpp`, `CppBench.cpp` | Multi-threaded math computations (`std::thread`, `std::chrono`) |
| **Shell** | `build.sh` | Automated unsigned `.ipa` build and packaging via XcodeGen |

---

## 📲 Installation

1. Go to the **[Releases](https://github.com)** page and download the latest **`KernelPulse.ipa`**.
2. Sideload onto your iPhone (**iOS 15.0 – iOS 27.x** supported) using **TrollStore**, **LiveContainer**, **AltStore**, or **SideStore**.
