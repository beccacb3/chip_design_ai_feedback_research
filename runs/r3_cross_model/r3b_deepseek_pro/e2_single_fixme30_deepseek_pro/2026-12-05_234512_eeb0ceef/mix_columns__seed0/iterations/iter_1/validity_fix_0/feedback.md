### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting mix_columns testbench
========================================
[REQ_BYTE_EXTRACTION] Testing byte extraction...
[REQ_BYTE_EXTRACTION] PASSED
[REQ_GF_MULT_02] Testing GF multiplication by 2...
[REQ_GF_MULT_02] PASSED
[REQ_GF_MULT_04] Testing GF multiplication by 4...
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mix_columns__seed0/iterations/iter_0/testbench.sv:116: FAIL [REQ_GF_MULT_04] y0_upper_bits_01: mix_out_dec mismatch. Input=0x00400000, Expected=0xf6b67676, Got=0xf6ad766d
       Time: 23000 Scope: tb_mix_columns.check_dec
