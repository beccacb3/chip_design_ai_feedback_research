### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: write_first_read_last
Test: write_last_read_first
Test: simultaneous write to addr2, read from addr1
Test: simultaneous write to addr3, read from addr2
Test: combinational read from addr3
Test: read independence from 'we'
Test: read independence from clock
Test: read from address being written (same address)
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:169: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address mismatch. Expected old data 0, got xx
       Time: 121000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE
