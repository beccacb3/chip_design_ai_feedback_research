### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting MixColumns testbench...
PASS: byte0_distinct extraction
PASS: byte3_distinct extraction
PASS: all_bytes_distinct extraction
PASS: GF mult 02 MSB set
PASS: GF mult 02 MSB clear
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e4_functional_coverage_deepseek/2026-11-30_154146_6f57b7f/mix_columns__seed0/iterations/iter_1/testbench.sv:152: FAIL [REQ_GF_MULT_04]: y0_upper_bits_00 - dec mismatch: input=00000010 expected=d0d0f0e0 got=90d0b0e0
       Time: 6000  Scope: tb_mix_columns.check_gf_mult_04
