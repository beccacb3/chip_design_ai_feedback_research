### Requirement Group `[REQ_EXTRACT_FIELDS]`
Requirement: The EX_Rd and EX_Shamt fields must be extracted from the sign-extended immediate
value. EX_Rd is bits [15:11] and EX_Shamt is bits [10:6] of EX_SignExtImm.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_EXTRACT_FIELDS.sv:188: FAIL: [REQ_EXTRACT_FIELDS] shamt_field_nonzero: EX_Shamt mismatch. Expected 0d, got 06
       Time: 60000 Scope: tb_REQ_EXTRACT_FIELDS.check_extract_fields
