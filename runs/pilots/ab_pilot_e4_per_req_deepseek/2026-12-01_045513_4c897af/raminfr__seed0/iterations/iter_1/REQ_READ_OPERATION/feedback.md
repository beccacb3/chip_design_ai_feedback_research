### Requirement Group `[REQ_READ_OPERATION]`
Requirement: Data from the memory location specified by 'dpra' is continuously available at the output 'dpo'.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_READ_OPERATION] read_first_address passed
INFO: [REQ_READ_OPERATION] read_last_address passed
INFO: [REQ_READ_OPERATION] read_zero_data passed
INFO: [REQ_READ_OPERATION] read_nonzero_data passed
FATAL: /work/runs/ab_pilot_e4_per_req_deepseek/2026-12-01_045513_4c897af/raminfr__seed0/iterations/iter_0/req_tbs/tb_REQ_READ_OPERATION.sv:59: FAIL: [REQ_READ_OPERATION] Read mismatch at address 4: expected 0, got x
       Time: 98000 Scope: tb_REQ_READ_OPERATION.check_read
