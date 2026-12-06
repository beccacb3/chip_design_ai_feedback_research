### Requirement Group `[REQ_08]`
Requirement: During busy state, on the opposite SPI clock phase, the next MOSI bit is driven from the shift register, and when the word length is complete, the received data is captured, slave select is deasserted if no more data, and the module returns to idle.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting MSB MOSI phase test
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_08.sv:155: FAIL: [REQ_08] msb_mosi_phase - First bit expected 1, got 0
       Time: 116000 Scope: tb_REQ_08.test_msb_mosi_phase
