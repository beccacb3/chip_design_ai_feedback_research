### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### compile feedback
Compilation failed:
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:63: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:96: error: Unable to bind wire/reg/memory `dut.rMX_ALU' in `tb_REQ_INSTRUCTION_DECODE.check_alu_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:96: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:105: error: Unable to bind wire/reg/memory `dut.rMX_NPC' in `tb_REQ_INSTRUCTION_DECODE.check_branch_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:105: error: Unable to bind wire/reg/memory `dut.rMX_NPC' in `tb_REQ_INSTRUCTION_DECODE.check_branch_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:105: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:114: error: Unable to bind wire/reg/memory `dut.rMX_STK' in `tb_REQ_INSTRUCTION_DECODE.check_call_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:114: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:117: error: Unable to bind wire/reg/memory `dut.rMX_SHA' in `tb_REQ_INSTRUCTION_DECODE.check_call_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:117: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:126: error: Unable to bind wire/reg/memory `dut.rMX_SRC' in `tb_REQ_INSTRUCTION_DECODE.check_movlw_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:126: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:129: error: Unable to bind wire/reg/memory `dut.rMX_TGT' in `tb_REQ_INSTRUCTION_DECODE.check_movlw_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:129: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:132: error: Unable to bind wire/reg/memory `dut.rMX_DST' in `tb_REQ_INSTRUCTION_DECODE.check_movlw_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:132: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:141: error: Unable to bind wire/reg/memory `dut.rMX_TBL' in `tb_REQ_INSTRUCTION_DECODE.check_table_op_decode'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:141: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:153: error: Unable to bind wire/reg/memory `dut.rMX_ALU' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:153: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:159: error: Unable to bind wire/reg/memory `dut.rMX_ALU' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:159: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:165: error: Unable to bind wire/reg/memory `dut.rMX_ALU' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:165: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:171: error: Unable to bind wire/reg/memory `dut.rMX_ALU' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:171: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:177: error: Unable to bind wire/reg/memory `dut.rMX_BCC' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:177: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:214: error: Unable to bind wire/reg/memory `dut.rMX_SKP' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:214: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:220: error: Unable to bind wire/reg/memory `dut.rMX_STA' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:220: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:226: error: Unable to bind wire/reg/memory `dut.rMX_SRC' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:226: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:232: error: Unable to bind wire/reg/memory `dut.rMX_DST' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:232: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:238: error: Unable to bind wire/reg/memory `dut.rMX_NPC' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:238: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:243: error: Unable to bind wire/reg/memory `dut.rMX_STK' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:243: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:248: error: Unable to bind wire/reg/memory `dut.rMX_SHA' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:248: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:254: error: Unable to bind wire/reg/memory `dut.rMX_BSR' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:254: error: Unable to elaborate condition expression.
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:260: error: Unable to bind wire/reg/memory `dut.rMX_FSR' in `tb_REQ_INSTRUCTION_DECODE'
/work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:260: error: Unable to elaborate condition expression.
45 error(s) during elaboration.
