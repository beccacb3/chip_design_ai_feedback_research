### Requirement Group `[REQ_03]`
Requirement: A send error is asserted when a write is attempted while the input buffer is not empty, and is cleared on reset or when res_senderr is asserted.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: write_when_full
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_03.sv:144: FAIL: [REQ_03] After first write, buffempty should be 0, got 1
       Time: 45000 Scope: tb_REQ_03
