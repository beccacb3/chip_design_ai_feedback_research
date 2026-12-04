### Requirement Group `[REQ_PREAMBLE_DETECTION]`
Requirement: The module must detect the MDIO frame preamble and start sequence. The preamble consists of 32 consecutive 1s on the 
MDIO line, followed by a start-of-frame pattern (01). The state machine tracks the preamble using the mdio_run register 
and the cnt_32 counter. The module must only proceed to the address phase after successfully detecting the complete 
preamble and start pattern.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: preamble_start
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mdio_slave__seed0/iterations/iter_1/req_tbs/tb_REQ_PREAMBLE_DETECTION.sv:120: FAIL: [REQ_PREAMBLE_DETECTION] reg_read not asserted for read opcode
       Time: 505000 Scope: tb_REQ_PREAMBLE_DETECTION.check_read_start
