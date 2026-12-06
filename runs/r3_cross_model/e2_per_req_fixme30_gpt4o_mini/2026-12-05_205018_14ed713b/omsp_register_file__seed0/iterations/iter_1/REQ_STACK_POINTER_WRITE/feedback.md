### Requirement Group `[REQ_STACK_POINTER_WRITE]`
Requirement: When reg_sp_wr is asserted, the stack pointer register r1 is updated with the stack pointer value reg_sp_val, with bit 0 masked to zero. This takes priority over increment operations but not over destination writes or reset.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_POINTER_WRITE.sv:88: FAIL: [REQ_STACK_POINTER_WRITE] Stack pointer write active failed.
       Time: 20000 Scope: tb_REQ_STACK_POINTER_WRITE.test_sp_write_active
