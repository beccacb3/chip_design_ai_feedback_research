### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting reset_active scenario
Starting reset_released scenario
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_01.sv:178: FAIL: [REQ_01] After write, buffempty expected 0, got 1
       Time: 45000 Scope: tb_REQ_01
