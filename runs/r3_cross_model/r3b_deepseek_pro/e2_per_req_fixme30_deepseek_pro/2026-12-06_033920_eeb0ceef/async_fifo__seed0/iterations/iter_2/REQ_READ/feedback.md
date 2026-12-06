### Requirement Group `[REQ_READ]`
Requirement: Legal enabled reads retrieve stored data in FIFO order and advance the read pointer.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:61: warning: task definition for "reset_all" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:102: warning: task definition for "wait_read_available" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:115: warning: task definition for "read_and_check" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:139: warning: task definition for "check_empty_aempty" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:168: warning: task definition for "check_full_afull" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:374: error: Enable of unknown task ``expected_data_q.pop_front''.
/work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/async_fifo__seed0/iterations/iter_1/req_tbs/tb_REQ_READ.sv:375: error: Enable of unknown task ``expected_data_q.pop_front''.
2 error(s) during elaboration.
