### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted, the module must decompose the input operands into their
sign, exponent, and mantissa components, and propagate the operation mode and rounding mode
through the pipeline stages for subsequent processing.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:92: FAIL: [REQ_OPERAND_DECOMPOSITION] Operand decomposition failed for opa: 4000000000000000, opb: 4000000000000000
       Time: 266000 Scope: tb_REQ_OPERAND_DECOMPOSITION.check_operand_decomposition
