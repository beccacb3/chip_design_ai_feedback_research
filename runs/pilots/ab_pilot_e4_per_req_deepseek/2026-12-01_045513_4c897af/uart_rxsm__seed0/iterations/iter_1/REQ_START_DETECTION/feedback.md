### Requirement Group `[REQ_START_DETECTION]`
Requirement: The receiver waits for a start bit and validates the start condition before receiving data.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_START_DETECTION tests...
  Testing waiting_high scenario...
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/uart_rxsm__seed0/iterations/iter_0/req_tbs/tb_REQ_START_DETECTION.sv:71: FAIL: [REQ_START_DETECTION]  should be high when RxD is high
       Time: 66000 Scope: tb_REQ_START_DETECTION.check_condition
