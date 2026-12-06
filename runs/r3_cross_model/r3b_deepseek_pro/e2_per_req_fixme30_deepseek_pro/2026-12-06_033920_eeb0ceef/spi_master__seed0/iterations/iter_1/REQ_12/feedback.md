### Requirement Group `[REQ_12]`
Requirement: The MOSI output is driven high when slave select is deasserted, otherwise it reflects the internal MOSI signal.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Check MOSI high when SS is deasserted
Test 2: Check MOSI reflects internal MOSI when SS is asserted
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_12.sv:153: FAIL: [REQ_12] MOSI expected 1 (MSB of 0xA5) on first bit, got 0
       Time: 105000 Scope: tb_REQ_12
