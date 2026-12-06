### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: PHY address mismatch during WRITE
Test 1 PASSED
Test 2: PHY address mismatch during READ
Test 2 PASSED
Test 3: Multiple mismatches in sequence
Test 3 PASSED
Test 4: Valid frame after mismatch
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:118: FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Read data mismatch. Expected 0xaa55, got 0xzzzz
       Time: 6970000 Scope: tb_REQ_ADDRESS_MISMATCH_IGNORE.mdio_send_frame
