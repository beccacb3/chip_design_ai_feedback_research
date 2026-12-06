### Requirement Group `[REQ_01]`
Requirement: Reset initializes all internal state, including buffer flags, SPI control signals, shift registers, counters, and output signals.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Checking reset values after reset release
Test 2: Verifying reset during active transaction
Test 3: Verifying reset clears internal state
Test 4: Verifying reset with different SPI modes
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_01.sv:243: FAIL: [REQ_01] Mode 2: sck should be 1 after reset, got 0
       Time: 785000 Scope: tb_REQ_01.$unm_blk_39
