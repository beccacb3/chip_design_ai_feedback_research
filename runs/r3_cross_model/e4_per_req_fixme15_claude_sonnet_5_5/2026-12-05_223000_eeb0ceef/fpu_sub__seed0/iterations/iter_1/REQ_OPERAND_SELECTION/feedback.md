### Requirement Group `[REQ_OPERAND_SELECTION]`
Requirement: When enabled, the module selects the smaller and larger operands based on
the comparison result. The exponent and mantissa of the smaller operand
are stored in exponent_small and mantissa_small, while those of the larger
operand are stored in exponent_large and mantissa_large. This selection
ensures that the subtraction is always performed as larger minus smaller.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:33: syntax error
/work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:33: error: Port ``big'' has already been declared a port.
/work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:38: error: Syntax error in task/function port declaration.
/work/runs/r3_cross_model/e4_per_req_fixme15_claude_sonnet_5_5/2026-12-05_223000_eeb0ceef/fpu_sub__seed0/iterations/iter_0/req_tbs/tb_REQ_OPERAND_SELECTION.sv:44: syntax error
