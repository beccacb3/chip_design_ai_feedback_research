### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== [REQ_RESET] Testing reset_active ===
=== [REQ_RESET] Testing reset_with_stall ===
=== [REQ_RESET] Testing reset_with_flush ===
=== [REQ_NORMAL_PASS_THROUGH] Testing normal_operation ===
=== [REQ_NORMAL_PASS_THROUGH] Testing normal_with_data ===
=== [REQ_NORMAL_PASS_THROUGH] Testing normal_with_control ===
=== [REQ_EX_STALL] Testing ex_stall_active ===
=== [REQ_EX_STALL] Testing ex_stall_with_id_stall ===
=== [REQ_EX_STALL] Testing ex_stall_with_flush ===
=== [REQ_EX_STALL] Testing stall_with_changed_operand ===
=== [REQ_ID_STALL_OR_FLUSH] Testing id_stall_active ===
=== [REQ_ID_STALL_OR_FLUSH] Testing id_flush_active ===
=== [REQ_ID_STALL_OR_FLUSH] Testing id_stall_with_aluop ===
=== [REQ_ID_STALL_OR_FLUSH] Testing id_flush_with_memread ===
=== [REQ_ID_STALL_OR_FLUSH] Testing stall_with_register_write ===
=== [REQ_ID_STALL_OR_FLUSH] Testing flush_with_memory_write ===
=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing positive_immediate ===
=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing negative_immediate ===
=== [REQ_SIGN_EXTEND_IMMEDIATE] Testing zero_immediate ===
=== [REQ_LINK_REG_DST] Testing link_operation ===
=== [REQ_LINK_REG_DST] Testing rd_destination ===
=== [REQ_LINK_REG_DST] Testing rt_destination ===
=== [REQ_EXTRACT_FIELDS] Testing rd_field_nonzero ===
FATAL: /work/runs/r3_cross_model/e3_single_fixme30_deepseek_pro/2026-12-06_060829_eeb0ceef/idex_stage__seed0/iterations/iter_1/testbench.sv:827: [REQ_EXTRACT_FIELDS] FAIL: EX_Shamt not extracted correctly (expected 0x07)
       Time: 610000 Scope: tb_IDEX_Stage
