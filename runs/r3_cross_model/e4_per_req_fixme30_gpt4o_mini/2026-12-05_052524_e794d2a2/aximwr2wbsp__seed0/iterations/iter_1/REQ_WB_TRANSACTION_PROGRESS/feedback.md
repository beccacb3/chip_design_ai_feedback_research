### Requirement Group `[REQ_WB_TRANSACTION_PROGRESS]`
Requirement: While a Wishbone transaction is in progress (stb asserted), the module
must monitor the Wishbone slave response. On ack, the torso pointer
advances. On stall, the strobe is held. When the neck pointer catches
up to the torso, the cycle is deasserted. The neck pointer advances
when the slave accepts the transfer (no stall) and there is data
available.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:122: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:145: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:173: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:194: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:225: warning: extra digits given for sized hex constant.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:112: error: o_wb_cyc Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:113: error: o_wb_stb Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:159: error: o_wb_cyc Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:160: error: o_wb_stb Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:213: error: o_wb_cyc Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:214: error: o_wb_stb Unable to assign to unresolved wires.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/aximwr2wbsp__seed0/iterations/iter_0/req_tbs/tb_REQ_WB_TRANSACTION_PROGRESS.sv:217: error: o_wb_cyc Unable to assign to unresolved wires.
7 error(s) during elaboration.
