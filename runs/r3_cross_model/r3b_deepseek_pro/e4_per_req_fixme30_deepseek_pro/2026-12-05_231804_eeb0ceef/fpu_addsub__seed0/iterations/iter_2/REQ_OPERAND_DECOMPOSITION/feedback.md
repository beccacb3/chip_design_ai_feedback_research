### Requirement Group `[REQ_OPERAND_DECOMPOSITION]`
Requirement: When the enable signal is asserted, the module must decompose the input operands into their
sign, exponent, and mantissa components, and propagate the operation mode and rounding mode
through the pipeline stages for subsequent processing.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38: error: Function tb_REQ_OPERAND_DECOMPOSITION.unpack_double port sign is not an input port.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38:      : Function arguments must be input ports.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38: error: Function tb_REQ_OPERAND_DECOMPOSITION.unpack_double port exp is not an input port.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38:      : Function arguments must be input ports.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38: error: Function tb_REQ_OPERAND_DECOMPOSITION.unpack_double port mant is not an input port.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:38:      : Function arguments must be input ports.
/work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/fpu_addsub__seed0/iterations/iter_1/req_tbs/tb_REQ_OPERAND_DECOMPOSITION.sv:82: assert: elaborate.cc:3838: failed assertion dscope->elab_stage() >= 3
Aborted (core dumped)
