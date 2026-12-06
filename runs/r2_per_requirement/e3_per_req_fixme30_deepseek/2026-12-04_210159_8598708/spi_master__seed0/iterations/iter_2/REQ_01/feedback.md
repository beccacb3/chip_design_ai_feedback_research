### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing reset_active scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_01.sv:82: FAIL: [REQ_01] reset_active: mosi not low after reset, got 1
       Time: 16000 Scope: tb_REQ_01.check_reset_state
