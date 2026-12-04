### Requirement Group `[REQ_START_DETECTION]`
Requirement: The receiver waits for a start bit and validates the start condition before receiving data.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: waiting_high
Test: idle_low
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:66: FAIL: [REQ_START_DETECTION] RxIdle should be high in idle state
       Time: 140000 Scope: tb_REQ_START_DETECTION.check_idle_state
