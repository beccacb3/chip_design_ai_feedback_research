### Requirement Group `[REQ_STACK_POINTER_WRITE]`
Requirement: When reg_sp_wr is asserted, the stack pointer register r1 is updated with the stack pointer value reg_sp_val, with bit 0 masked to zero. This takes priority over increment operations but not over destination writes or reset.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_STACK_POINTER_WRITE tests...
  sp_write_active: PASS
  sp_write_odd_value: PASS
  sp_write_with_increment: PASS
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_POINTER_WRITE.sv:113: FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority: SP mismatch. Expected abcd, got abcc
       Time: 261000 Scope: tb_REQ_STACK_POINTER_WRITE.check_sp
