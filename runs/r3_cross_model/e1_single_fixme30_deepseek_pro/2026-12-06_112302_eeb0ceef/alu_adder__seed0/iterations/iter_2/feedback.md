### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting ALU Adder Testbench
ADDER_WIDTH = 8

--- Test 1: Basic operations (ORsel=0, XORsel=0) ---
PASS: basic_zeros
PASS: basic_ones
PASS: basic_mixed
PASS: basic_cin1

--- Test 2: XORsel=1, ORsel=0 ---
PASS: xor_carry_00
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/alu_adder__seed0/iterations/iter_2/testbench.sv:131: FAIL: xor_carry_01 - carry_out mismatch. Got 000, Expected 001
       Time: 7000 Scope: tb_alu_adder.check_operation
