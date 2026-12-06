### Requirement Group `[REQ_EXTRACT_FIELDS]`
Requirement: The EX_Rd and EX_Shamt fields must be extracted from the sign-extended immediate
value. EX_Rd is bits [15:11] and EX_Shamt is bits [10:6] of EX_SignExtImm.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: rd_field_nonzero
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/idex_stage__seed0/iterations/iter_1/req_tbs/tb_REQ_EXTRACT_FIELDS.sv:228: FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. ID_SignExtImm=0x05400, Expected=0x15, Got=0x0a
       Time: 35000 Scope: tb_REQ_EXTRACT_FIELDS.check_extract_fields
