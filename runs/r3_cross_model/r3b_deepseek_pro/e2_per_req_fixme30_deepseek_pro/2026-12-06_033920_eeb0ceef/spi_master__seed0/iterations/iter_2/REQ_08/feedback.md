### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting SPI Master Testbench for REQ_08
Testing msb_mosi_phase
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:203: FAIL: [REQ_08] MOSI bit 7 mismatch. Expected 1, got 0
       Time: 106000 Scope: tb_REQ_08.verify_mosi
