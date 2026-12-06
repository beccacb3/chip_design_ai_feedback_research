### Requirement Group `[REQ_ENC_SUM_PARTIAL]`
Requirement: For each output byte position j, the module computes sum_p[j] as the XOR 
of the three input column bytes excluding col[j]. This partial sum is 
used in the encryption MixColumns transformation to combine the 
appropriate column bytes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mix_columns__seed0/iterations/iter_0/req_tbs/tb_REQ_ENC_SUM_PARTIAL.sv:69: FAIL: [REQ_ENC_SUM_PARTIAL] sum_p0_nonzero: mix_out_enc byte 0 mismatch. Expected 0x07, got 0x0f. Input=0x04020100, sum_p[0]=0x07
       Time: 10000 Scope: tb_REQ_ENC_SUM_PARTIAL.check_sum_p
