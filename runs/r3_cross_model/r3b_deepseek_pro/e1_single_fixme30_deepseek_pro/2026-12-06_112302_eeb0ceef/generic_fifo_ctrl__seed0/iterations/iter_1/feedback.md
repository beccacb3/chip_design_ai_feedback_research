### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting generic_fifo_ctrl testbench
Parameters: AWIDTH=3, RAM_DEPTH=8, EARLY_READ=0, CLOCK_CROSSING=1
ALMOST_EMPTY_THRESH=1, ALMOST_FULL_THRESH=6
Test 1: Reset behavior
Test 1 PASSED
Test 2: Single write
Test 2 PASSED
Test 3: Read from empty
Test 3 PASSED
Test 4: Write to full
Test 4 PASSED
Test 5: Fill and empty FIFO
Test 5 PASSED
Test 6: Almost full threshold
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/generic_fifo_ctrl__seed0/iterations/iter_1/testbench.sv:367: FAIL: Test 6 - walmost_full should be 0 before threshold
       Time: 2202000 Scope: tb_generic_fifo_ctrl.test_almost_full
