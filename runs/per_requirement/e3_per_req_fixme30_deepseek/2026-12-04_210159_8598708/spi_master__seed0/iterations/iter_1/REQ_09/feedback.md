### Requirement Group `[REQ_09]`
Requirement: On word completion, the producer flag toggles only if no previous character is pending. A read event acknowledges a pending character by toggling the consumer flag.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: char_received_toggle
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_09.sv:109: FAIL: [REQ_09] buffempty after write - buffempty expected 0, got 1
       Time: 26000 Scope: tb_REQ_09.check_buffempty
