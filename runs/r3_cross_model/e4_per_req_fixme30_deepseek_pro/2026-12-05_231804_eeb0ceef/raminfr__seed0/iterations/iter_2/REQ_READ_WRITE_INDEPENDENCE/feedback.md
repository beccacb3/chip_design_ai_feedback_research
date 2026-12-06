### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting scenario: write_first_read_last
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/raminfr__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:61: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address 1. Expected: 0, Got: xx
       Time: 31000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.check_read
