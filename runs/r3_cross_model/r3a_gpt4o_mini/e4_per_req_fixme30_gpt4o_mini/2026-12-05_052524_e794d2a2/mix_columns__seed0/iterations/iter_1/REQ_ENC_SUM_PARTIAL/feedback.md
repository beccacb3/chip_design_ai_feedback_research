### Requirement Group `[REQ_ENC_SUM_PARTIAL]`
Requirement: For each output byte position j, the module computes sum_p[j] as the XOR 
of the three input column bytes excluding col[j]. This partial sum is 
used in the encryption MixColumns transformation to combine the 
appropriate column bytes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mix_columns__seed0/iterations/iter_0/req_tbs/tb_REQ_ENC_SUM_PARTIAL.sv:40: FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[3] mismatch: expected 0, got 05
       Time: 1000 Scope: tb_REQ_ENC_SUM_PARTIAL.check_sum_p
