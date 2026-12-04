### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing MSB first MOSI phase...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_08.sv:138: FAIL: [REQ_08] MOSI bit 0 mismatch: expected 00000001, got z
       Time: 120000 Scope: tb_REQ_08.check_mosi_phase
