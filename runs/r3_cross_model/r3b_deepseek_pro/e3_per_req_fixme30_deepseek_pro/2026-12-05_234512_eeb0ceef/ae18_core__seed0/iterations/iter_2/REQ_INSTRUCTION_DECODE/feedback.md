### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:196: FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for iwb_stb_o assertion
       Time: 2155000 Scope: tb_REQ_INSTRUCTION_DECODE.feed_instruction
