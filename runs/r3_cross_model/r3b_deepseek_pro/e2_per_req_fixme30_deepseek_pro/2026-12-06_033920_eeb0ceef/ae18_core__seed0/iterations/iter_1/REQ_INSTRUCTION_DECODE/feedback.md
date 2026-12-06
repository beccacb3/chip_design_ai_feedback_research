### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INSTRUCTION_DECODE tests...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:215: FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: rMXALU expected 4, got 0
       Time: 115000 Scope: tb_REQ_INSTRUCTION_DECODE.check_decode_alu_add
