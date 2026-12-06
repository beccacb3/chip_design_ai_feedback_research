### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_GMA_ACK_STATE.sv:89: FAIL: [REQ_GMA_ACK_STATE] Acknowledgment not received after address.
       Time: 90000 Scope: tb_REQ_GMA_ACK_STATE
