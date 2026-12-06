### Requirement Group `[REQ_CLOCK_DIVIDER]`
Requirement: The clock enable counter CE_Cntr divides the system clock to generate the SPI clock rate. When CE is asserted, the counter is reloaded with a value based on the configured rate rRate. When SS is asserted (low), the counter decrements each clock cycle, and CE is asserted when the counter reaches zero or Ld is set.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/spixif__seed0/iterations/iter_0/req_tbs/tb_REQ_CLOCK_DIVIDER.sv:82: FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: CE_Cntr should not be loaded.
       Time: 30000 Scope: tb_REQ_CLOCK_DIVIDER.rate_zero_reload
