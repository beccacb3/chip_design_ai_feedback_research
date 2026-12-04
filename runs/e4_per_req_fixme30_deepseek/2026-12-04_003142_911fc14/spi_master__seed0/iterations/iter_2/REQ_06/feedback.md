### Requirement Group `[REQ_06]`
Requirement: During busy state, the prescaler counter increments until it reaches the demultiplexed prescaler value, then resets and increments the SPI clock counter.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing prescaler = 0 (divide by 1)
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_06.sv:204: FAIL: [REQ_06] sck period mismatch for prescaler 0: expected 1 cycles, got 2
       Time: 285000 Scope: tb_REQ_06.check_prescaler_counting
