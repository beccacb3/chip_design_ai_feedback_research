### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: alignment_shift
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:69: FAIL: [REQ_OPERAND_ALIGNMENT] Ready did not deassert
       Time: 405000 Scope: tb_REQ_OPERAND_ALIGNMENT.apply_and_wait
