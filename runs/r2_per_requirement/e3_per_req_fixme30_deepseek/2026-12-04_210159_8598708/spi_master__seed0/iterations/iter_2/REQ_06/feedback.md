### Requirement Group `[REQ_06]`
Requirement: During busy state, the prescaler counter increments until it reaches the demultiplexed prescaler value, then resets and increments the SPI clock counter.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing prescaler counting with prescaler=0
Testing prescaler counting with prescaler=1
Testing prescaler counting with prescaler=2
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_06.sv:129: FAIL: [REQ_06] No sck edges detected for prescaler value 2
       Time: 1266000 Scope: tb_REQ_06.check_prescaler_counting
