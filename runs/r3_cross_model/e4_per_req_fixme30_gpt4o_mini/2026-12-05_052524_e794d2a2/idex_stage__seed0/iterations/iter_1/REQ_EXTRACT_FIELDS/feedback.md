### Requirement Group `[REQ_EXTRACT_FIELDS]`
Requirement: The EX_Rd and EX_Shamt fields must be extracted from the sign-extended immediate
value. EX_Rd is bits [15:11] and EX_Shamt is bits [10:6] of EX_SignExtImm.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/idex_stage__seed0/iterations/iter_0/req_tbs/tb_REQ_EXTRACT_FIELDS.sv:79: FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected: 00001, Got: 00000
       Time: 30000 Scope: tb_REQ_EXTRACT_FIELDS.check_fields
