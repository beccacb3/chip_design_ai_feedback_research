### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_GMA_ACK_STATE.sv:51: FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged
       Time: 165000 Scope: tb_REQ_GMA_ACK_STATE.i2c_write
