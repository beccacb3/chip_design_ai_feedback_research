### Requirement Group `[REQ_ROUNDING_MODES]`
Requirement: When the enable signal is asserted, the module must apply the rounding mode specified by the
rmode input. The supported modes are round-to-nearest-even (00), round-toward-zero (01),
round-toward-positive-infinity (10), and round-toward-negative-infinity (11). The rounding
logic must be applied to the sum or diff result based on the operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_ROUNDING_MODES.sv:91: FAIL: [REQ_ROUNDING_MODES] Expected 4000000000000000, got 4010000000000000 for opa=4000000000000000, opb=4000000000000000, op=0, rmode=00
       Time: 245000 Scope: tb_REQ_ROUNDING_MODES.perform_operation
