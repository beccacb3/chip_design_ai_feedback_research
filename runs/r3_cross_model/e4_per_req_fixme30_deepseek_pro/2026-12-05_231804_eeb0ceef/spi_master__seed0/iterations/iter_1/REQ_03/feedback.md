### Requirement Group `[REQ_03]`
Requirement: A send error is asserted when a write is attempted while the input buffer is not empty, and is cleared on reset or when res_senderr is asserted.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test: write_when_full
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_03.sv:131: FAIL: [REQ_03] buffempty not 0 after first write
       Time: 85000 Scope: tb_REQ_03.test_write_when_full
