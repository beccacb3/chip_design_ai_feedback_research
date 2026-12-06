### Requirement Group `[REQ_CLOCK_DIVIDER]`
Requirement: The clock enable counter CE_Cntr divides the system clock to generate the SPI clock rate. When CE is asserted, the counter is reloaded with a value based on the configured rate rRate. When SS is asserted (low), the counter decrements each clock cycle, and CE is asserted when the counter reaches zero or Ld is set.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing rate_zero_reload...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:121: FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected ~50 SCK edges in 100 clocks, got 0
       Time: 1076000 Scope: tb_REQ_CLOCK_DIVIDER.test_rate_zero_reload
