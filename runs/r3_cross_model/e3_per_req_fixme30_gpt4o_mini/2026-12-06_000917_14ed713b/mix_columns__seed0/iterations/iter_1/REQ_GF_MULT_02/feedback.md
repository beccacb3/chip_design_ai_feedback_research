### Requirement Group `[REQ_GF_MULT_02]`
Requirement: The aes_mult_02 function performs Galois Field (2^8) multiplication by 2 
as defined in AES. It left-shifts the input byte and conditionally XORs 
with 0x1b when the most significant bit is set, implementing the 
polynomial reduction step.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mix_columns__seed0/iterations/iter_0/req_tbs/tb_REQ_GF_MULT_02.sv:28: FAIL: [REQ_GF_MULT_02] Expected 1b, got e5 for operand ff
       Time: 1000 Scope: tb_REQ_GF_MULT_02.check_aes_mult_02
