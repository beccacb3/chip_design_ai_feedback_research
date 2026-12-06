### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:84: warning: task definition for "test_wdt_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:99: warning: task definition for "test_wdt_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:112: warning: task definition for "test_wdt_cleared" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:126: warning: task definition for "test_wdt_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:138: warning: task definition for "test_wdt_write_enable" has an empty port declaration list!
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:166: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:169: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:172: syntax error
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:175: error: malformed statement
/work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:178: syntax error
I give up.
