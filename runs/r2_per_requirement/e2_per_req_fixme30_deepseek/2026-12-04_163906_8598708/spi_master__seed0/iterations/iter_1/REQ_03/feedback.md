### Requirement Group `[REQ_03]`
Requirement: A send error is asserted when a write is attempted while the input buffer is not empty, and is cleared on reset or when res_senderr is asserted.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: write_when_full
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/spi_master__seed0/iterations/iter_0/req_tbs/tb_REQ_03.sv:94: FAIL: [REQ_03] write when full - senderr = 0, expected 1
       Time: 81000 Scope: tb_REQ_03.check_senderr
