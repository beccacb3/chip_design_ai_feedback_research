### Requirement Group `[REQ_EXTRACT_FIELDS]`
Requirement: The EX_Rd and EX_Shamt fields must be extracted from the sign-extended immediate
value. EX_Rd is bits [15:11] and EX_Shamt is bits [10:6] of EX_SignExtImm.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Starting REQ_EXTRACT_FIELDS tests ===
Test 1: rd_field_nonzero (rd=0x15, shamt=0x00)
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EXTRACT_FIELDS.sv:231: FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected 10101, got 01010 (ID_SignExtImm=00101010000000000)
       Time: 26000 Scope: tb_REQ_EXTRACT_FIELDS.drive_and_check
