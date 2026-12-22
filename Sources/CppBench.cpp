#include "CppBench.hpp"
#include <cmath>
#include <chrono>
#include <vector>

double run_cpp_cpu_benchmark(void) {
    auto start = std::chrono::high_resolution_clock::now();
    std::vector<double> table(1024);
    for (int j = 0; j < 1024; ++j) {
        table[j] = std::sin(j * 0.01);
    }
    volatile double acc = 1.0;
    for (int i = 1; i < 25000000; ++i) {
        acc += table[i & 1023] * std::cos(i * 0.002);
    }
    auto end = std::chrono::high_resolution_clock::now();
    std::chrono::duration<double, std::milli> elapsed = end - start;
    return elapsed.count();
}
