### Requirement Group `[REQ_PIPELINE_CONTROL]`
Requirement: When the enable signal is asserted, the module must advance the pipeline stages by
incrementing the count register. The ready signal must be asserted when the pipeline has
completed processing, which occurs after the count reaches the appropriate value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Measured pipeline depth: 25 cycles
Test 1: pipeline_disabled
PASS: pipeline_disabled
Test 2: pipeline_advance
PASS: pipeline_advance
Test 3: pipeline_complete
PASS: pipeline_complete
Test 4: pipeline_near_complete
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_PIPELINE_CONTROL.sv:169: FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not asserted after pipeline started.
       Time: 1495000 Scope: tb_REQ_PIPELINE_CONTROL
