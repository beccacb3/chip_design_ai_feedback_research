### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_WB_TRANSACTION_PROGRESS tests
  Test: wb_ack_received
  PASS: wb_ack_received
  Test: wb_stall_active
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:315: FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - strobe deasserted after first ack
       Time: 285000 Scope: tb_REQ_WB_TRANSACTION_PROGRESS.test_wb_stall_active
