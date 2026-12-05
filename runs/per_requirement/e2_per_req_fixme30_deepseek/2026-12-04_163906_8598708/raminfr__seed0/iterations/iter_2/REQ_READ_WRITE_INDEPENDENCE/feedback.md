### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Write first, read last
Test 2: Read first, write last
Test 3: Simultaneous read/write at different addresses
Test 4: Read during write to same address
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/raminfr__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:165: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address: expected old value 00, got ff
       Time: 236000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.$unm_blk_9
