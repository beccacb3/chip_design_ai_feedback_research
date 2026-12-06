### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_msb_mosi_phase...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_08.sv:225: FAIL: [REQ_08] MOSI bit mismatch at bit 0. Expected 1, got 0
       Time: 115000 Scope: tb_REQ_08.$unm_blk_34
