### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Initial reset
Test 2: Normal data load
Test 3: Another data load
Test 4: Scan mode data load
Test 5: Scan mode with different data
Test 6: Back to normal mode
Test 7: Asynchronous reset during normal operation
Test 8: Asynchronous reset during scan mode
Test 9: Reset with no clock edge
FATAL: /work/runs/e1_monolithic_deepseek/2026-12-01_052711_6028ece/dffr_async__seed0/iterations/iter_1/testbench.sv:39: FAIL: Data before reset - q mismatch. Expected 2, got f
       Time: 87000 Scope: tb_dffr_async.check_outputs
