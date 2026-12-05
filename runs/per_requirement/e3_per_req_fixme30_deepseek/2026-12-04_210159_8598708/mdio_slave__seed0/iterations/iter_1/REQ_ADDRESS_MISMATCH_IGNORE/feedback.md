### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mdio_slave__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:43: syntax error
