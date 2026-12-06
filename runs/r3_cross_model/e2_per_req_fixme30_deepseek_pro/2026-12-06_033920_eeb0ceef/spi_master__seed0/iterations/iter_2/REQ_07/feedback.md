### Requirement Group `[REQ_07]`
Requirement: During busy state, on the appropriate SPI clock phase, data is shifted in from MISO and shifted out through the shift register, with the bit order determining the direction of shifting.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting tb_REQ_07 tests...
Running test_msb_shift_miso_0...
PASS: msb_shift_miso_0
Running test_msb_shift_miso_1...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_07.sv:335: FAIL: [REQ_07] msb_shift_miso_1: MOSI bit 0 mismatch. Expected 0, got 1
       Time: 925000 Scope: tb_REQ_07.test_msb_shift_miso_1
