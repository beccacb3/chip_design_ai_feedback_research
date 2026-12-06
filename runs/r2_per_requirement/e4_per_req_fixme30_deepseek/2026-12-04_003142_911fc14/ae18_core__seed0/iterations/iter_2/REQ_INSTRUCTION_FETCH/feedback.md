### Requirement Group `[REQ_INSTRUCTION_FETCH]`
Requirement: The core fetches instructions from instruction memory via the Wishbone bus. It drives the instruction address, strobe, and byte selects during the fetch sequence. The fetched data is latched into the instruction pipeline registers (rROMLAT, rIREG). The instruction fetch address is updated based on the current program counter or interrupt vector.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_INSTRUCTION_FETCH.sv:278: FAIL: [REQ_INSTRUCTION_FETCH] Test timeout
       Time: 100000000 Scope: tb_REQ_INSTRUCTION_FETCH
