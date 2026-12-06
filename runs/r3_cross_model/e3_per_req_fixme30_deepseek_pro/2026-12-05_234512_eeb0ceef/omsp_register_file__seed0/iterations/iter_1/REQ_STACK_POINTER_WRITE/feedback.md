### Requirement Group `[REQ_STACK_POINTER_WRITE]`
Requirement: When reg_sp_wr is asserted, the stack pointer register r1 is updated with the stack pointer value reg_sp_val, with bit 0 masked to zero. This takes priority over increment operations but not over destination writes or reset.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_STACK_POINTER_WRITE tests...
==============================================
Running test_sp_write_active...
PASS: test_sp_write_active
Running test_sp_write_odd_value...
PASS: test_sp_write_odd_value
Running test_sp_write_with_increment...
PASS: test_sp_write_with_increment
Running test_destination_write_priority...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/omsp_register_file__seed0/iterations/iter_0/req_tbs/tb_REQ_STACK_POINTER_WRITE.sv:279: FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority: Expected SP=0xbeef (dest write priority), got 0xbeee
       Time: 370000 Scope: tb_REQ_STACK_POINTER_WRITE.test_destination_write_priority
