#include "CppBench.hpp"
#include <cmath>
#include <chrono>
#include <vector>
#include <thread>

static void worker_loop(int iterations) {
    std::vector<double> table(1024);
    for (int j = 0; j < 1024; ++j) {
        table[j] = std::sin(j * 0.01);
    }
    volatile double acc = 1.0;
    for (int i = 1; i < iterations; ++i) {
        acc += table[i & 1023] * std::cos(i * 0.002);
    }
}

double run_cpp_cpu_benchmark(void) {
    auto start = std::chrono::high_resolution_clock::now();
    worker_loop(25000000);
    auto end = std::chrono::high_resolution_clock::now();
    std::chrono::duration<double, std::milli> elapsed = end - start;
    return elapsed.count();
}

double run_cpp_multicore_benchmark(int threads) {
    if (threads < 1) threads = 1;
    auto start = std::chrono::high_resolution_clock::now();
    std::vector<std::thread> pool;
    pool.reserve(threads);
    for (int t = 0; t < threads; ++t) {
        pool.emplace_back(worker_loop, 25000000);
    }
    for (auto &th : pool) {
        th.join();
    }
    auto end = std::chrono::high_resolution_clock::now();
    std::chrono::duration<double, std::milli> elapsed = end - start;
    return elapsed.count();
}
