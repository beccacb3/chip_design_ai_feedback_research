### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting test: wb_ack_received
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:228: FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone address mismatch: expected 0001000, got 0000000
       Time: 55000 Scope: tb_REQ_WB_TRANSACTION_PROGRESS.wait_for_wb_start
