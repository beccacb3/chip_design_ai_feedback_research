### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test 1: Initialize all memory locations with writes ===
=== Test 2: Read back all initialized locations ===
=== Test 3: Overwrite same address multiple times ===
=== Test 4: Write enable = 0 does not modify memory ===
=== Test 5: Simultaneous read and write to different addresses ===
=== Test 6: Write to same address as read (read-during-write) ===
=== Test 7: Corner cases - address boundaries ===
=== Test 8: Data patterns ===
=== Test 9: Back-to-back writes ===
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/raminfr__seed0/iterations/iter_1/testbench.sv:71: FAIL: Read mismatch at addr 12. Expected 11, got 25
       Time: 787000 Scope: tb_raminfr.check_read
