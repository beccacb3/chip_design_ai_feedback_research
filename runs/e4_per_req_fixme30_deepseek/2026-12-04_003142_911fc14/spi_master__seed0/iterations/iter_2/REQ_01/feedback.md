### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_01.sv:76: FAIL: [REQ_01] reset_active_with_inputs: data bus not high impedance after reset
       Time: 40000 Scope: tb_REQ_01.check_reset_state
