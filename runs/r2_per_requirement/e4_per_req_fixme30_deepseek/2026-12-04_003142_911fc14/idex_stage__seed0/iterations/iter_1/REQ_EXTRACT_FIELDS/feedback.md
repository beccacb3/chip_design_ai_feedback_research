### Requirement Group `[REQ_EXTRACT_FIELDS]`
Requirement: The EX_Rd and EX_Shamt fields must be extracted from the sign-extended immediate
value. EX_Rd is bits [15:11] and EX_Shamt is bits [10:6] of EX_SignExtImm.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EXTRACT_FIELDS.sv:172: FAIL: [REQ_EXTRACT_FIELDS] rd_field_nonzero: EX_SignExtImm mismatch. Expected 00000000, got 00000540
       Time: 40000 Scope: tb_REQ_EXTRACT_FIELDS.check_extract_fields
