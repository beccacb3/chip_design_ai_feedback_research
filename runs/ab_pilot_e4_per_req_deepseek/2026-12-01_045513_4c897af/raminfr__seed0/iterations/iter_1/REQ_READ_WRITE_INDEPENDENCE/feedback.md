### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: write_first_read_last - write then read same address
Test 2: write_last_read_first - read then write same address
Test 3: Simultaneous read/write at different addresses
Test 4: Read independence from write enable
Test 5: Read independence from clock
Test 6: Multiple simultaneous operations
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:162: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Multiple ops: Read at addr 10 = 10, expected 1e
       Time: 226000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.$ivl_for_loop0
