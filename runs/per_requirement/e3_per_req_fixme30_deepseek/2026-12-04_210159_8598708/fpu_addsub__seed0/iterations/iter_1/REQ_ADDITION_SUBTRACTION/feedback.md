### Requirement Group `[REQ_ADDITION_SUBTRACTION]`
Requirement: When the enable signal is asserted, the module must perform either addition or subtraction
of the aligned mantissas based on the propagated operation mode. The result must be stored
in the sum or diff registers, and the sign of the result must be determined based on the
comparison of the operands.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_ADDITION_SUBTRACTION.sv:106: FAIL: [REQ_ADDITION_SUBTRACTION] addition_operation: expected 0000000000000000, got 4008000000000000
       Time: 290000 Scope: tb_REQ_ADDITION_SUBTRACTION.check_addition_operation
