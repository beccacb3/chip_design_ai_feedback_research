### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/aximwr2wbsp__seed0/iterations/iter_1/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:148: FAIL: [REQ_WB_TRANSACTION_PROGRESS] o_axi_bvalid should be high after ACK
       Time: 45000 Scope: tb_REQ_WB_TRANSACTION_PROGRESS.test_wb_ack_received
