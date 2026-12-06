### Requirement Group `[REQ_GF_MULT_02]`
Requirement: The aes_mult_02 function performs Galois Field (2^8) multiplication by 2 
as defined in AES. It left-shifts the input byte and conditionally XORs 
with 0x1b when the most significant bit is set, implementing the 
polynomial reduction step.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_GF_MULT_02 verification...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mix_columns__seed0/iterations/iter_0/req_tbs/tb_REQ_GF_MULT_02.sv:111: FAIL: [REQ_GF_MULT_02] For byte=0x01 at pos=0, expected mix_out_enc=0x03010102, got 0x01010302
       Time: 5000 Scope: tb_REQ_GF_MULT_02.test_single_byte
