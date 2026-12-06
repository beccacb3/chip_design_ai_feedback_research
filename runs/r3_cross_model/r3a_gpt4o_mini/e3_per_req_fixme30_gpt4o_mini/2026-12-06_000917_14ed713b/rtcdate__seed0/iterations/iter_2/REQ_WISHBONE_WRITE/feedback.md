### Requirement Group `[REQ_WISHBONE_WRITE]`
Requirement: When a valid Wishbone write operation occurs (i_wb_cyc, i_wb_stb, and i_wb_we are all asserted), the day, month, and year registers are updated from the write data. The day is taken from bits [5:0], the month from bits [12:8], and the year from bits [29:16]. If the corresponding byte of write data is 0xFF, that register is not updated.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:86: warning: task definition for "test_write_day" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:94: warning: task definition for "test_write_month" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:102: warning: task definition for "test_write_year" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:110: warning: task definition for "test_write_day_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:118: warning: task definition for "test_write_month_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:126: warning: task definition for "test_write_year_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:134: warning: task definition for "test_write_all_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:146: warning: Static variable initialization requires explicit lifetime in this context.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:152: error: 'test_write_day' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:86:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:152: warning: task definition for "test_write_day" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:159: error: 'test_write_month' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:94:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:159: warning: task definition for "test_write_month" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:166: error: 'test_write_year' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:102:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:166: warning: task definition for "test_write_year" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:173: error: 'test_write_day_disabled' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:110:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:173: warning: task definition for "test_write_day_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:180: error: 'test_write_month_disabled' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:118:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:180: warning: task definition for "test_write_month_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:187: error: 'test_write_year_disabled' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:126:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:187: warning: task definition for "test_write_year_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:194: error: 'test_write_all_disabled' has already been declared in this scope.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:134:      : It was declared here as a task.
/work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/rtcdate__seed0/iterations/iter_1/req_tbs/tb_REQ_WISHBONE_WRITE.sv:194: warning: task definition for "test_write_all_disabled" has an empty port declaration list!
