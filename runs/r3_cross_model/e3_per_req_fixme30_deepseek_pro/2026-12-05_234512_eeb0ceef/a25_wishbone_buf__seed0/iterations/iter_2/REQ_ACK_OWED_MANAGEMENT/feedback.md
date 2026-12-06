### Requirement Group `[REQ_ACK_OWED_MANAGEMENT]`
Requirement: An acknowledgment is owed when a write request is pushed while the output acknowledgment
is not currently asserted. This occurs when a write is buffered but not immediately
acknowledged. The owed acknowledgment is cleared when there is no new request and the
output acknowledgment is asserted, indicating the pending write has been acknowledged.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:45: warning: task definition for "idle_cycle" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:82: warning: task definition for "apply_accepted" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:93: warning: task definition for "clear_inputs" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:154: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:217: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:242: sorry: break statements not supported.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/a25_wishbone_buf__seed0/iterations/iter_1/req_tbs/tb_REQ_ACK_OWED_MANAGEMENT.sv:309: sorry: break statements not supported.
