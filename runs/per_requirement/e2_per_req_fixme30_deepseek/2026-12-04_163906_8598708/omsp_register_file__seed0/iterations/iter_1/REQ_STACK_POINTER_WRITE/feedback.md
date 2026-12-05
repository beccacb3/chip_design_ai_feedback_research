### Requirement Group `[REQ_STACK_POINTER_WRITE]`
Requirement: When reg_sp_wr is asserted, the stack pointer register r1 is updated with the stack pointer value reg_sp_val, with bit 0 masked to zero. This takes priority over increment operations but not over destination writes or reset.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_POINTER_WRITE.sv:89: FAIL: [REQ_STACK_POINTER_WRITE] SP write active failed, expected 0x1234, got 0x0000
       Time: 50000 Scope: tb_REQ_STACK_POINTER_WRITE
