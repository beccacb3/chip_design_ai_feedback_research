### Requirement Group `[REQ_WRITE_DISABLED]`
Requirement: When the write enable signal 'we' is low, no data is written to the memory, and the memory content remains unchanged.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/raminfr__seed0/iterations/iter_1/req_tbs/tb_REQ_WRITE_DISABLED.sv:58: FAIL: [REQ_WRITE_DISABLED] Read mismatch at address 0. Expected: a0, Got: xx
       Time: 186000 Scope: tb_REQ_WRITE_DISABLED.check_read
