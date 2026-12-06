### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted, the module must decompose the input operands into their
sign, exponent, and mantissa components, and propagate the operation mode and rounding mode
through the pipeline stages for subsequent processing.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:76: FAIL: [REQ_OPERAND_DECOMPOSITION] Operation mismatch: op=1 rm=0 opa=4008000000000000 opb=3ff0000000000000 expected=4000000000000000 got=4008000000000000
       Time: 267000 Scope: tb_REQ_OPERAND_DECOMPOSITION.check_operation
