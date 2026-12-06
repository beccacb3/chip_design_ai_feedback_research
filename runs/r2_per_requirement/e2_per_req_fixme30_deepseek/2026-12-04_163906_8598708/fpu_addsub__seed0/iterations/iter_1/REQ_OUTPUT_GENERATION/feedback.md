### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the enable signal is asserted and the pipeline has completed processing (count_ready is
asserted), the module must generate the final output. If an infinity input was detected, the
output must be set to an infinity representation; otherwise, the output must be the packed
result from the pipeline.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:70: FAIL: [REQ_OUTPUT_GENERATION] normal_output: Expected 3fe0000000000000, got 4008000000000000
       Time: 287000 Scope: tb_REQ_OUTPUT_GENERATION.check_output
