### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running test_wb_ack_received...
PASS: wb_ack_received
Running test_wb_stall_active...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:213: FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall
       Time: 255000 Scope: tb_REQ_WB_TRANSACTION_PROGRESS.test_wb_stall_active
