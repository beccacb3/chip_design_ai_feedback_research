### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting async_fifo self-checking testbench
Parameters: W=8, DP=4
============================================
[REQ_RESET] Testing both domains reset...
[REQ_RESET] Both reset test passed
[REQ_RESET] Testing write domain reset...
FATAL: /work/runs/r3_cross_model/e2_single_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/async_fifo__seed0/iterations/iter_1/testbench.sv:243: FAIL [REQ_READ]: Post-reset write data should be readable - rd_data=xx, expected=bb
       Time: 1521076 Scope: tb_async_fifo.check_rd_data
