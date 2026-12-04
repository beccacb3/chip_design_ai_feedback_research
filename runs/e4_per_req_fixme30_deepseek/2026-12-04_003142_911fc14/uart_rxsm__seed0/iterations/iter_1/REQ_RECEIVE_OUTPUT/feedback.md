### Requirement Group `[REQ_RECEIVE_OUTPUT]`
Requirement: Transfer received parallel data and the error bit to RD and indicate availability through WE_RHR.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: output_enabled
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_RECEIVE_OUTPUT.sv:121: FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR mismatch: expected 1, got 0
       Time: 1830000 Scope: tb_REQ_RECEIVE_OUTPUT.send_frame
