### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:112: warning: task definition for "initialize_memory" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:127: warning: task definition for "reset_dut" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:163: warning: task definition for "check_sleep_entry" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:191: warning: task definition for "test_wake_high_priority" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:217: warning: task definition for "test_wake_low_priority" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:143: sorry: Subroutine ports with unpacked dimensions are not yet supported.
1 error(s) during elaboration.
