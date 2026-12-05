### Requirement Group `[REQ_WISHBONE_SYNC]`
Requirement: The core synchronizes with the Wishbone buses. The core waits for the instruction and data bus acknowledgments to match the strobe signals before advancing. The clock and reset outputs are driven to external components.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WISHBONE_SYNC.sv:95: FAIL: [REQ_WISHBONE_SYNC] instruction_bus_waiting: iwb_stb_o should be high
       Time: 26000 Scope: tb_REQ_WISHBONE_SYNC
