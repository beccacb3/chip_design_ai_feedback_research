### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
mt48lc8m16a2 SDRAM Self-Checking Testbench
========================================
Test 1: Basic write and read
at time    200515 ns ERROR: Bank 0 is not Precharged.
at time    200525 ns ERROR: Bank 0 is not Precharged.
at time    200535 ns ERROR: Bank 0 is not Precharged.
at time    200545 ns ERROR: Bank 0 is not Precharged.
at time    200605 ns ERROR: tWR violation during Precharge bank 0
at time    200655 ns ERROR: tRP violation during Activate bank 0
at time    200665 ns ERROR: Bank 0 is not Precharged.
at time    200675 ns ERROR: Bank 0 is not Precharged.
at time    200685 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_3/testbench.sv:202: FAIL: Test 1, Cycle 1 - DQ mismatch. Expected 0xa5a5, got 0xzzzz
       Time: 200721000 Scope: tb_mt48lc8m16a2.check_dq_output
