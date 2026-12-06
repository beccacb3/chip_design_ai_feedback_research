### Requirement Group `[REQ_GF_MULT_02]`
Requirement: The aes_mult_02 function performs Galois Field (2^8) multiplication by 2 
as defined in AES. It left-shifts the input byte and conditionally XORs 
with 0x1b when the most significant bit is set, implementing the 
polynomial reduction step.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mix_columns__seed0/iterations/iter_1/req_tbs/tb_REQ_GF_MULT_02.sv:76: FAIL: [REQ_GF_MULT_02] aes_mult_02(01) in byte0 failed. Expected 03010102, got 01010302
       Time: 5000 Scope: tb_REQ_GF_MULT_02.test_aes_mult_02_byte
