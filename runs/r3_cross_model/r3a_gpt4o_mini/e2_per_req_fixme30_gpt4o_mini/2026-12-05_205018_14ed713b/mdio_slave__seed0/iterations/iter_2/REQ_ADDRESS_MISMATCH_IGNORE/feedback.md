### Requirement Group `[REQ_ADDRESS_MISMATCH_IGNORE]`
Requirement: If the received physical address does not match the dev_addr input, the module must ignore the rest of the frame. 
The state machine must return to the idle/wait state without asserting any read or write control signals, and without 
capturing any register data.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:115: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDRESS_MISMATCH_IGNORE.sv:115: error: malformed statement
