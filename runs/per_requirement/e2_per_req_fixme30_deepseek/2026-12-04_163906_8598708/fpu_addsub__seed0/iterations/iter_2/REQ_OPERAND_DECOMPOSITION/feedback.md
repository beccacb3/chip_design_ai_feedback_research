### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted, the module must decompose the input operands into their
sign, exponent, and mantissa components, and propagate the operation mode and rounding mode
through the pipeline stages for subsequent processing.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:73: FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready
       Time: 1026000 Scope: tb_REQ_OPERAND_DECOMPOSITION.send_operation
