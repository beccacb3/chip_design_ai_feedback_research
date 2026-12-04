### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: PHY address mismatch during read
Test 2: PHY address mismatch during write
Test 3: Verify module works with correct address after mismatch
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:199: FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Module failed to respond to correct address after mismatch
       Time: 2020000 Scope: tb_REQ_ADDRESS_MISMATCH_IGNORE
