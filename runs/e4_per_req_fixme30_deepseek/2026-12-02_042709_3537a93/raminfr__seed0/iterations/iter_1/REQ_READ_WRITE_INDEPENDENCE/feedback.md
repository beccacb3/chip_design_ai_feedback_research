### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing write_first_read_last scenario...
Testing write_last_read_first scenario...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-02_042709_3537a93/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:64: FAIL: [REQ_READ_WRITE_INDEPENDENCE]    write_last_read_first_initial - Read at addr 1 = xx, expected 0
       Time: 28000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.check_read
