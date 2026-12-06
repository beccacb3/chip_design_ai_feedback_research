### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_READ_WRITE_INDEPENDENCE tests...
Test: write_first_read_last
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:59: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address 1. Expected: 00, Got: xx
       Time: 31000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.check_read
