### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1 passed: [REQ_RESET]     reset_active
Test 0 passed: [REQ_RESET] reset_with_stall
Test 1 passed: [REQ_RESET] reset_with_flush
Test 4 passed: [REQ_NORMAL_PASS_THROUGH] normal_operation
Test 5 passed: [REQ_NORMAL_PASS_THROUGH] normal_with_data
Test 6 passed: [REQ_NORMAL_PASS_THROUGH] normal_with_control
Test 7 passed: [REQ_EX_STALL] ex_stall_active
Test 8 passed: [REQ_EX_STALL] ex_stall_with_id_stall
Test 9 passed: [REQ_EX_STALL] ex_stall_with_flush
Test 10 passed: [REQ_EX_STALL] stall_with_changed_operand
FATAL: /work/runs/e4_functional_coverage_deepseek/2026-12-01_072958_6028ece/idex_stage__seed0/iterations/iter_1/testbench.sv:341: [REQ_ID_STALL_OR_FLUSH] EX_TrapCond not cleared
       Time: 180000 Scope: tb_IDEX_Stage.check_id_stall_flush
