### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: PHY address mismatch during WRITE
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:193: FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_addr changed unexpectedly. Expected 0x3, got 0xf
       Time: 1380000 Scope: tb_REQ_ADDRESS_MISMATCH_IGNORE.check_reg_addr_unchanged
