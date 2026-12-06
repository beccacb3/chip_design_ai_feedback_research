### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:62: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:87: warning: task definition for "check_decode_alu_add" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:115: warning: task definition for "check_decode_alu_sub" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:138: warning: task definition for "check_decode_alu_and" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:161: warning: task definition for "check_decode_alu_xor" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:184: warning: task definition for "check_decode_branch" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:203: warning: task definition for "check_decode_call" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:226: warning: task definition for "check_decode_movlw" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:249: warning: task definition for "check_decode_table_op" has an empty port declaration list!
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:104: error: Unable to bind wire/reg/memory `dut.rMXDst' in `tb_REQ_INSTRUCTION_DECODE.check_decode_alu_add'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:104: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:151: error: Unable to bind wire/reg/memory `dut.rMXDst' in `tb_REQ_INSTRUCTION_DECODE.check_decode_alu_and'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:151: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:128: error: Unable to bind wire/reg/memory `dut.rMXDst' in `tb_REQ_INSTRUCTION_DECODE.check_decode_alu_sub'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:128: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:174: error: Unable to bind wire/reg/memory `dut.rMXDst' in `tb_REQ_INSTRUCTION_DECODE.check_decode_alu_xor'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:174: error: Unable to elaborate condition expression.
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:238: error: Unable to bind wire/reg/memory `dut.rMXDst' in `tb_REQ_INSTRUCTION_DECODE.check_decode_movlw'
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:238: error: Unable to elaborate condition expression.
10 error(s) during elaboration.
