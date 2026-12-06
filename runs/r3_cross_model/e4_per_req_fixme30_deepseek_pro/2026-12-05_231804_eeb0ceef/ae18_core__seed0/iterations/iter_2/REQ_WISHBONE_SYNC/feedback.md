### Requirement Group `[REQ_WISHBONE_SYNC]`
Requirement: The core synchronizes with the Wishbone buses. The core waits for the instruction and data bus acknowledgments to match the strobe signals before advancing. The clock and reset outputs are driven to external components.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
==============================================
Starting REQ_WISHBONE_SYNC tests
==============================================
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_SYNC.sv:148: FAIL: [REQ_WISHBONE_SYNC] reset_output_asserted: wb_rst_o not asserted during reset
       Time: 145000 Scope: tb_REQ_WISHBONE_SYNC.test_reset_output_asserted
