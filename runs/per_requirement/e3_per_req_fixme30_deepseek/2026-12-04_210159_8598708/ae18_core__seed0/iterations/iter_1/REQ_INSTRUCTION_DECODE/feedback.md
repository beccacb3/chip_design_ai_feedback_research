### Requirement Group `[REQ_INSTRUCTION_DECODE]`
Requirement: The core decodes the fetched instruction and generates control signals for operand selection, ALU operation, destination, skip conditions, next PC selection, status flag updates, stack operations, and table operations. The decoded control signals are latched into the rMX* registers during the appropriate clock phase.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_INSTRUCTION_DECODE tests...
Testing ADD instruction decode...
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_INSTRUCTION_DECODE.sv:355: FAIL: [REQ_INSTRUCTION_DECODE] Test timeout
       Time: 100000000 Scope: tb_REQ_INSTRUCTION_DECODE
