### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_READ_WRITE_INDEPENDENCE tests...
Test: write_first_read_last
Test: write_last_read_first
Test: asynchronous read during write
Test: simultaneous read/write at different addresses
Test: read independence from we
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/raminfr__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:64: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address 6. Expected: 00, Got: ee
       Time: 431000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.check_read
