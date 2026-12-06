### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting async_fifo self-checking testbench
Parameters: W=8, DP=4
============================================
[REQ_RESET] Testing both domains reset...
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/testbench.sv:232: FAIL [REQ_EMPTY_FLAGS]: After both resets, aempty should be asserted - aempty=0, expected=00000000000000000000000000000001
       Time: 347684 Scope: tb_async_fifo.check_aempty
