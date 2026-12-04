### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the enable signal is asserted and the pipeline has completed processing (count_ready is
asserted), the module must generate the final output. If an infinity input was detected, the
output must be set to an infinity representation; otherwise, the output must be the packed
result from the pipeline.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:113: FAIL: [REQ_OUTPUT_GENERATION] Infinity output mismatch. Expected: 7ff0000000000000, Got: 4008000000000000
       Time: 267000 Scope: tb_REQ_OUTPUT_GENERATION.check_infinity_output
