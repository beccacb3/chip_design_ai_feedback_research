### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting fpu_addsub self-checking testbench
========================================
[REQ_RESET] Testing reset behavior...
[REQ_RESET] Reset tests passed.
[REQ_OPERAND_DECOMPOSITION] Testing operand decomposition...
[REQ_OPERAND_DECOMPOSITION] Operand decomposition tests passed.
[REQ_SPECIAL_CASE_INFINITY] Testing special cases...
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/testbench.sv:303: FAIL: [REQ_SPECIAL_CASE_INFINITY] both_infinity: +inf - +inf should be NaN
       Time: 8385000 Scope: tb_fpu_addsub.test_special_cases
