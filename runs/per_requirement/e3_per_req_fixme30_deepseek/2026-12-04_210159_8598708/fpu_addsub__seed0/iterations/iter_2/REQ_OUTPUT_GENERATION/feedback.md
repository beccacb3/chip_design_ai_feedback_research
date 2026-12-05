### Requirement Group `[REQ_OUTPUT_GENERATION]`
Requirement: When the enable signal is asserted and the pipeline has completed processing (count_ready is
asserted), the module must generate the final output. If an infinity input was detected, the
output must be set to an infinity representation; otherwise, the output must be the packed
result from the pipeline.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_OUTPUT_GENERATION tests...
Testing output_ready scenario...
PASS: output_ready scenario
Testing output_not_ready scenario...
PASS: output_not_ready scenario
Testing infinity_output scenario...
PASS: infinity_output scenario
Testing normal_output scenario...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OUTPUT_GENERATION.sv:65: FAIL: [REQ_OUTPUT_GENERATION] normal_output 0.1+0.2: Expected out=0x3fd3333333333333, got 0x3fd3333333333334
       Time: 2136000 Scope: tb_REQ_OUTPUT_GENERATION.check_output
