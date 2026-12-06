### Requirement Group `[REQ_CLOCK_DIVIDER]`
Requirement: The clock enable counter CE_Cntr divides the system clock to generate the SPI clock rate. When CE is asserted, the counter is reloaded with a value based on the configured rate rRate. When SS is asserted (low), the counter decrements each clock cycle, and CE is asserted when the counter reaches zero or Ld is set.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_rate_zero_reload...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spixif__seed0/iterations/iter_1/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:105: FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SCK did not toggle when CE expected every cycle.
       Time: 195000 Scope: tb_REQ_CLOCK_DIVIDER.test_rate_zero_reload
