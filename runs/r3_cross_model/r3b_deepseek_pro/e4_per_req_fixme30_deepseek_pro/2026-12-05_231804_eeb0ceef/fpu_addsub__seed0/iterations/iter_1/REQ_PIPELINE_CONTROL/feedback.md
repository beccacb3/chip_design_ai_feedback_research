### Requirement Group `[REQ_PIPELINE_CONTROL]`
Requirement: When the enable signal is asserted, the module must advance the pipeline stages by
incrementing the count register. The ready signal must be asserted when the pipeline has
completed processing, which occurs after the count reaches the appropriate value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: pipeline_disabled
Test: pipeline_advance
Test: pipeline_near_complete
Test: pipeline_complete and ready_asserted
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_PIPELINE_CONTROL.sv:75: FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready should be asserted at pipeline completion: ready should be 1 but is 0
       Time: 395000 Scope: tb_REQ_PIPELINE_CONTROL.check_ready_asserted
