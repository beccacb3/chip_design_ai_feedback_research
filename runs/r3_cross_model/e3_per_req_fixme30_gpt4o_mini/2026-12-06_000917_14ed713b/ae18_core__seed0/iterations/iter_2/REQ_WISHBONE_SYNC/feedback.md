### Requirement Group `[REQ_WISHBONE_SYNC]`
Requirement: The core synchronizes with the Wishbone buses. The core waits for the instruction and data bus acknowledgments to match the strobe signals before advancing. The clock and reset outputs are driven to external components.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_SYNC.sv:92: FAIL: [REQ_WISHBONE_SYNC] wb_rst_o does not match rst_i
       Time: 20000 Scope: tb_REQ_WISHBONE_SYNC.bus_synced
