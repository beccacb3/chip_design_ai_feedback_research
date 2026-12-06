### Requirement Group `[REQ_WISHBONE_SYNC]`
Requirement: The core synchronizes with the Wishbone buses. The core waits for the instruction and data bus acknowledgments to match the strobe signals before advancing. The clock and reset outputs are driven to external components.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: reset_output_asserted
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WISHBONE_SYNC.sv:196: FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted: wb_rst_o should be 1 during reset
       Time: 135000 Scope: tb_REQ_WISHBONE_SYNC
