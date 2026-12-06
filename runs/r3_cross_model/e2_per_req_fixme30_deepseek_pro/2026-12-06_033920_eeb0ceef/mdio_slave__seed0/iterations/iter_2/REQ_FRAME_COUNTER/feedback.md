### Requirement Group `[REQ_FRAME_COUNTER]`
Requirement: The module must maintain a frame counter (cnt_32) to track progress through the 32-bit MDIO frame. The counter 
increments on each active clock cycle during the frame and resets to zero when the frame is complete or when an 
error condition causes the module to return to the idle state. The counter value is used to generate phase 
completion flags (ok_5, ok_10, ok_16, ok_32).


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Counter disabled in idle state
Test 1 PASSED
Test 2: Counter enabled during frame
Test 2 PASSED
Test 3: Preamble terminal count
Test 3 PASSED
Test 4: Counter reset on error
Test 4 PASSED
Test 5: Read PHY terminal count (ok_5)
Test 5 PASSED
Test 6: Write PHY terminal count (ok_5)
Test 6 PASSED
Test 7: Read register terminal count (ok_10)
Test 7 PASSED
Test 8: Write register terminal count (ok_10)
Test 8 PASSED
Test 9: Read data terminal count (ok_16 for read)
Test 9 PASSED
Test 10: Write data terminal count (ok_16 for write)
Test 10 PASSED
Test 11: Read frame complete terminal count (ok_32 for read)
Test 11 PASSED
Test 12: Write frame complete terminal count (ok_32 for write)
Test 12 PASSED
Test 13: Complete write operation with output verification
Test 13 PASSED
Test 14: Complete read operation with output verification
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_FRAME_COUNTER.sv:683: FAIL: [REQ_FRAME_COUNTER] Read operation: reg_read not asserted
       Time: 13380000 Scope: tb_REQ_FRAME_COUNTER.check_read_outputs
