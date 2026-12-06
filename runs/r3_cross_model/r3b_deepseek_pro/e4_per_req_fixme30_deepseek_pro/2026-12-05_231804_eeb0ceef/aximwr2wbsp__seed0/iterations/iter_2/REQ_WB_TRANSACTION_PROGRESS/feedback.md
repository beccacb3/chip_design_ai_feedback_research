### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: wb_ack_received
Test 1 PASSED
Test 2: wb_stall_active
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:180: FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc deassertion
       Time: 1205000 Scope: tb_REQ_WB_TRANSACTION_PROGRESS.wait_wb_cyc_end
