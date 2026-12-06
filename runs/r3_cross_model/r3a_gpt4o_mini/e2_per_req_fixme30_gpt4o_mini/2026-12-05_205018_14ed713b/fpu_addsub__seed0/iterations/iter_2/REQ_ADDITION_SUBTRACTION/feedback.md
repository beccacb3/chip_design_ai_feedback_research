### Requirement Group `[REQ_ADDITION_SUBTRACTION]`
Requirement: When the enable signal is asserted, the module must perform either addition or subtraction
of the aligned mantissas based on the propagated operation mode. The result must be stored
in the sum or diff registers, and the sign of the result must be determined based on the
comparison of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:153: FAIL: [REQ_ADDITION_SUBTRACTION] Expected 4000000000000000, got 4010000000000000
       Time: 265000 Scope: tb_REQ_ADDITION_SUBTRACTION.check_result
