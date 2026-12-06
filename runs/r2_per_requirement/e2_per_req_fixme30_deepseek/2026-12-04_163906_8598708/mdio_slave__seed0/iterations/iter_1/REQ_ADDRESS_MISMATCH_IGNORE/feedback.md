### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:217: FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_write: reg_write not asserted
       Time: 20200000 Scope: tb_REQ_ADDRESS_MISMATCH_IGNORE.test_matching_address
