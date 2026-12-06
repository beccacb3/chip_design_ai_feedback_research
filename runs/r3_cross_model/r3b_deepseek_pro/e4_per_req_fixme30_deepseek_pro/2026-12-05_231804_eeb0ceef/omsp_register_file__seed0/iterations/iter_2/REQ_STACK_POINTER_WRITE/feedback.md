### Requirement Group `[REQ_STACK_POINTER_WRITE]`
Requirement: When reg_sp_wr is asserted, the stack pointer register r1 is updated with the stack pointer value reg_sp_val, with bit 0 masked to zero. This takes priority over increment operations but not over destination writes or reset.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/omsp_register_file__seed0/iterations/iter_1/req_tbs/tb_REQ_STACK_POINTER_WRITE.sv:145: FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority_odd_dest: r1 mismatch. Expected 0xcaff, got 0xcafe
       Time: 157000 Scope: tb_REQ_STACK_POINTER_WRITE.check_r1
