### Requirement Group `[REQ_ENC_SUM_PARTIAL]`
Requirement: For each output byte position j, the module computes sum_p[j] as the XOR 
of the three input column bytes excluding col[j]. This partial sum is 
used in the encryption MixColumns transformation to combine the 
appropriate column bytes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mix_columns__seed0/iterations/iter_1/req_tbs/tb_REQ_ENC_SUM_PARTIAL.sv:60: FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[0] mismatch for input 01020304: expected 00, got 0e
       Time: 1000 Scope: tb_REQ_ENC_SUM_PARTIAL.check_sum_p
