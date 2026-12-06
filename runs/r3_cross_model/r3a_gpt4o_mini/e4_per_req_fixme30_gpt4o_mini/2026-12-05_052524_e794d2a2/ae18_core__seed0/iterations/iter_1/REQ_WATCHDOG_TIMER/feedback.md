### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:86: warning: task definition for "test_wdt_enabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:103: warning: task definition for "test_wdt_cleared" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:115: warning: task definition for "test_wdt_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:132: warning: task definition for "test_wdt_overflow" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:149: warning: task definition for "test_wdt_write_enable" has an empty port declaration list!
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:174: error: functions cannot have delay statements.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:165: error: functions cannot have delay statements.
2 error(s) during elaboration.
