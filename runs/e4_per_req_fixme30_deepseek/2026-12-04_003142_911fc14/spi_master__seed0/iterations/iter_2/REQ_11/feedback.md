### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing CPOL=0 (mode=2'b00)
CPOL=0 test completed successfully
Testing CPOL=1 (mode=2'b10)
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:171: FAIL: [REQ_11] SCK should be 1 in idle state for CPOL=1
       Time: 820000 Scope: tb_REQ_11.check_cpol_one
