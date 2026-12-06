### Requirement Group `[REQ_POINTER_WRAPAROUND]`
Requirement: Convert pointers between binary and Gray code and calculate occupancy correctly across wraparound.

### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:60: warning: task definition for "test_pointer_wraparound" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:122: warning: task definition for "check_full_empty" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:123: error: Unable to bind wire/reg/memory `write_count' in `tb_REQ_POINTER_WRAPAROUND.check_full_empty'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:123: error: Unable to elaborate condition expression.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:126: error: Unable to bind wire/reg/memory `read_count' in `tb_REQ_POINTER_WRAPAROUND.check_full_empty'
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/async_fifo__seed0/iterations/iter_0/req_tbs/tb_REQ_POINTER_WRAPAROUND.sv:126: error: Unable to elaborate condition expression.
4 error(s) during elaboration.
