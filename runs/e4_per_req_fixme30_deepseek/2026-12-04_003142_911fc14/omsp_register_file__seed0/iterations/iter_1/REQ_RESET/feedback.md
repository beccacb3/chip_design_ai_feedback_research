### Requirement Group `[REQ_RESET]`
Requirement: On power-up clear (puc), all registers r1 through r15 are reset to zero, and the status register r2 is cleared to zero, clearing all status flags and control bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: puc_asserted
Test 2: puc_with_dest_write
Test 3: puc_with_sr_write
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_RESET.sv:189: FAIL: [REQ_RESET] status write failed before reset
       Time: 116000 Scope: tb_REQ_RESET
