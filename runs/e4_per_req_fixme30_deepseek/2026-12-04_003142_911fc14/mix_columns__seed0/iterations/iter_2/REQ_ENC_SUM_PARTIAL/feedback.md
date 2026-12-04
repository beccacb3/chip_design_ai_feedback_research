### Requirement Group `[REQ_ENC_SUM_PARTIAL]`
Requirement: For each output byte position j, the module computes sum_p[j] as the XOR 
of the three input column bytes excluding col[j]. This partial sum is 
used in the encryption MixColumns transformation to combine the 
appropriate column bytes.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mix_columns__seed0/iterations/iter_1/req_tbs/tb_REQ_ENC_SUM_PARTIAL.sv:54: FAIL: [REQ_ENC_SUM_PARTIAL] scenario 1: sum_p[0] mismatch. Expected e6, got 81 (input=a53c7f12)
       Time: 1000 Scope: tb_REQ_ENC_SUM_PARTIAL.check_sum_p
