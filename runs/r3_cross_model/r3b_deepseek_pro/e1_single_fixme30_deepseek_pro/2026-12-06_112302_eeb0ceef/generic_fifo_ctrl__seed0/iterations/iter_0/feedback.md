### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting generic_fifo_ctrl testbench
Parameters: AWIDTH=3, RAM_DEPTH=8, EARLY_READ=0, CLOCK_CROSSING=1
ALMOST_EMPTY_THRESH=1, ALMOST_FULL_THRESH=6
Test 1: Reset behavior
Test 1 PASSED
Test 2: Single write
FAIL: After single write - rempty mismatch: got 0, expected 1
FAIL: After single write - mem_waddr mismatch: got  1, expected  0
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_0/testbench.sv:176: FAIL: After single write - Output mismatch detected
       Time: 402000 Scope: tb_generic_fifo_ctrl.check_outputs
