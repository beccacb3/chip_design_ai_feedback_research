### Requirement Group `[REQ_GF_MULT_02]`
Requirement: The aes_mult_02 function performs Galois Field (2^8) multiplication by 2 
as defined in AES. It left-shifts the input byte and conditionally XORs 
with 0x1b when the most significant bit is set, implementing the 
polynomial reduction step.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mix_columns__seed0/iterations/iter_0/req_tbs/tb_REQ_GF_MULT_02.sv:43: FAIL: [REQ_GF_MULT_02] operand_msb_clear: byte position 0: expected 02, got 00000001
       Time: 2000 Scope: tb_REQ_GF_MULT_02.check_mult_02
