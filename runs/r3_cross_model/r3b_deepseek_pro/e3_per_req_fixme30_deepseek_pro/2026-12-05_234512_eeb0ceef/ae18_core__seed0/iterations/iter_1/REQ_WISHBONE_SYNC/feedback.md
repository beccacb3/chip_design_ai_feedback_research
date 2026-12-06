### Requirement Group `[REQ_WISHBONE_SYNC]`
Requirement: The core synchronizes with the Wishbone buses. The core waits for the instruction and data bus acknowledgments to match the strobe signals before advancing. The clock and reset outputs are driven to external components.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WISHBONE_SYNC.sv:134: FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted: wb_rst_o expected 1, got x
       Time: 45000 Scope: tb_REQ_WISHBONE_SYNC.check_reset_asserted
