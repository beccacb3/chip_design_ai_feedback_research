### Requirement Group `[REQ_START_DETECTION]`
Requirement: The receiver waits for a start bit and validates the start condition before receiving data.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: waiting_high
PASS: waiting_high
Running test: idle_low
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/uart_rxsm__seed0/iterations/iter_1/req_tbs/tb_REQ_START_DETECTION.sv:172: FAIL: [REQ_START_DETECTION] idle_low: Expected RxWait=1 after glitch, got 0
       Time: 5030000 Scope: tb_REQ_START_DETECTION.test_idle_low
