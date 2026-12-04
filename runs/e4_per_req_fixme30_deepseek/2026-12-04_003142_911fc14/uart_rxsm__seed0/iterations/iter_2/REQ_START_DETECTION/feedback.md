### Requirement Group `[REQ_START_DETECTION]`
Requirement: The receiver waits for a start bit and validates the start condition before receiving data.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: waiting_high
Test: idle_low
Test: start_low
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/uart_rxsm__seed0/iterations/iter_1/req_tbs/tb_REQ_START_DETECTION.sv:108: FAIL: [REQ_START_DETECTION] RxStart should be high after start bit detection
       Time: 180000 Scope: tb_REQ_START_DETECTION.check_start_detection
