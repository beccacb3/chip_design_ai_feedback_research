### Requirement Group `[REQ_OPERAND_ALIGNMENT]`
Requirement: When the enable signal is asserted, the module must align the mantissas of the two operands
by shifting the smaller operand's mantissa right by the exponent difference. The hidden bit
must be included for normalized numbers, and bits shifted out must be tracked for rounding.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:56: warning: task definition for "test_operand_alignment" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:127: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:128: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:127: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:129: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:139: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:140: error: malformed statement
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:139: error: Malformed conditional expression.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/fpu_addsub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_ALIGNMENT.sv:141: syntax error
