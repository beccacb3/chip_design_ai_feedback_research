### Requirement Group `[REQ_READ_WRITE_INDEPENDENCE]`
Requirement: Read operations are independent of the clock signal and the write enable signal 'we', allowing simultaneous read and write operations at different addresses.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/raminfr__seed0/iterations/iter_1/req_tbs/tb_REQ_READ_WRITE_INDEPENDENCE.sv:49: FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read data mismatch at address 0: expected aa, got xx
       Time: 17000 Scope: tb_REQ_READ_WRITE_INDEPENDENCE.read_data
