### Requirement Group `[REQ_BYTE_EXTRACTION]`
Requirement: The module extracts four 8-bit bytes from the 32-bit input mix_in, 
where col[0] is the least significant byte and col[3] is the most significant byte.
This provides the individual column bytes used by all subsequent transformations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mix_columns__seed0/iterations/iter_1/req_tbs/tb_REQ_BYTE_EXTRACTION.sv:124: FAIL: [REQ_BYTE_EXTRACTION] byte0_distinct: mix_out_enc mismatch. Expected ababab4d, got ababe64d
       Time: 1000 Scope: tb_REQ_BYTE_EXTRACTION.check_mix_columns
