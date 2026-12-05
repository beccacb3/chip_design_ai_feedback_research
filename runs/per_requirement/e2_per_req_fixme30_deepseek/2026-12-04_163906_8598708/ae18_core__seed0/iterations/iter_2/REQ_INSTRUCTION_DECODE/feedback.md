### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Checking ADD instruction decode...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:96: FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not set ALU op to ADD
       Time: 90000 Scope: tb_REQ_INSTRUCTION_DECODE.check_decode_alu_add
