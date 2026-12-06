### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write first, read last
Test 2: Read first, write last
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:68: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address 4: expected 0, got xx
       Time: 61000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.check_read
