### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:137: FAIL: [REQ_07] MSB shift MOSI mismatch at bit 0, expected 1 got z
       Time: 70000 Scope: tb_REQ_07.test_msb_shift_miso_0
