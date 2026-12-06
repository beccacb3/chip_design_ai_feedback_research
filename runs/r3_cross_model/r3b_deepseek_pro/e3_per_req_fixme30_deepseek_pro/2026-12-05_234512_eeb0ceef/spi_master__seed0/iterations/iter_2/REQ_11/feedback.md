### Requirement Group `[REQ_11]`
Requirement: The SPI clock output is generated from the internal clock counter, inverted when the clock polarity bit of the mode is set.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
SPI Master Testbench - REQ_11: SCK CPOL Test
============================================
Running test: CPOL0_CPHA0_PRE1 (mode=00, prescaller=000)
PASS: CPOL0_CPHA0_PRE1 - SCK behavior verified (edges=         18, idle=0)
Running test: CPOL0_CPHA1_PRE1 (mode=01, prescaller=000)
PASS: CPOL0_CPHA1_PRE1 - SCK behavior verified (edges=         16, idle=0)
Running test: CPOL1_CPHA0_PRE1 (mode=10, prescaller=000)
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_1/req_tbs/tb_REQ_11.sv:157: FAIL: [REQ_11] CPOL1_CPHA0_PRE1 - Idle SCK level mismatch. Expected 1, got 0 (CPOL=1)
       Time: 946000 Scope: tb_REQ_11.verify_sck_behavior
