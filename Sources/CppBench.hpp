#ifndef CppBench_hpp
#define CppBench_hpp

#ifdef __cplusplus
extern "C" {
#endif

double run_cpp_cpu_benchmark(void);
double run_cpp_multicore_benchmark(int threads);

#ifdef __cplusplus
}
#endif

#endif
