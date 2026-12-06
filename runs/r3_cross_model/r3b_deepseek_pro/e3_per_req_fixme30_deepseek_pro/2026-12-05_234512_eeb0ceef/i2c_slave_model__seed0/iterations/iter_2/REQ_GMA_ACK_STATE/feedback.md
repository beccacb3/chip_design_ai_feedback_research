### Requirement Group `[REQ_GMA_ACK_STATE]`
Requirement: After acknowledging the memory address, the module transitions to the
data state and reloads the bit counter for the next byte transfer.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test: REQ_GMA_ACK_STATE - gma_ack_active ===
Verifying that after acknowledging the memory address,
the module transitions to the data state and reloads the bit counter.
Test 1.1: Write transaction - check state after memory address ACK
DEBUG i2c_slave; stop condition detected at               100000
DEBUG i2c_slave; start condition detected at               600000
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/i2c_slave_model__seed0/iterations/iter_1/req_tbs/tb_REQ_GMA_ACK_STATE.sv:613: FAIL: [REQ_GMA_ACK_STATE] Timeout - simulation did not complete within expected time
       Time: 1000000000 Scope: tb_REQ_GMA_ACK_STATE
