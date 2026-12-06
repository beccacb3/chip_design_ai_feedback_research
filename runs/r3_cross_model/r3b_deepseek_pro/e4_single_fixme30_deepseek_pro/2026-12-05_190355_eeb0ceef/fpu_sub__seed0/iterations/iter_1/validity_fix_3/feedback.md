### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Testing [REQ_RESET] ===
[REQ_RESET] PASS: reset_asserted
[REQ_RESET] PASS: reset_asserted_with_enable
=== Testing [REQ_OPERAND_DECOMPOSITION] ===
[REQ_OPERAND_DECOMPOSITION] PASS: enabled_operation with opa=400123456789abcd opb=3fffedcba9876543
[REQ_OPERAND_DECOMPOSITION] PASS: enabled_operation with opa=0000000000000001 opb=400123456789abcd
[REQ_OPERAND_DECOMPOSITION] PASS: enabled_operation with opa=0000000000000000 opb=400123456789abcd
[REQ_OPERAND_DECOMPOSITION] PASS: pipeline_disabled
=== Testing [REQ_OPERAND_COMPARISON] ===
[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=4011000000000000 opb=4002000000000000 fpu_op=0
[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=4002000000000000 opb=4001000000000000 fpu_op=0
[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=400123456789abcd opb=400123456789abcd fpu_op=0
[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=3ff1000000000000 opb=4002000000000000 fpu_op=0
=== Testing [REQ_SIGN_DETERMINATION] ===
[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=4011000000000000 opb=4001000000000000 fpu_op=0
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/fpu_sub__seed0/iterations/iter_1/testbench.sv:175: [REQ_SIGN_DETERMINATION] FAIL: sign mismatch. opa=c011000000000000 opb=4001000000000000 fpu_op=0 expected=1 got=0
       Time: 240000 Scope: tb_fpu_sub.test_comparison_and_sign
