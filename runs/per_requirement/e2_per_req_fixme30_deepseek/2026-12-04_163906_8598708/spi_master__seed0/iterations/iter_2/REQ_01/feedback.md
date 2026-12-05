### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_active scenario...
Testing reset_released scenario...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_01.sv:185: FAIL: [REQ_01] reset_released: buffempty not low after write (got 1)
       Time: 46000 Scope: tb_REQ_01.test_reset_released
