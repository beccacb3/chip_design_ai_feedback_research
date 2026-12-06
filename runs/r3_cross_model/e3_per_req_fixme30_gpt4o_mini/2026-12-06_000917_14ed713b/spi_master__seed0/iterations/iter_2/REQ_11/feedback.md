### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:92: FAIL: [REQ_11] SCK should be high when CPOL is 1
       Time: 140000 Scope: tb_REQ_11.test_spi_mode
