### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
INFO: [REQ_SLEEP_MODE] Test 1: sleep_entered
INFO: [REQ_SLEEP_MODE] Test 1 PASSED: Core entered sleep mode
INFO: [REQ_SLEEP_MODE] Test 2: sleep_state
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SLEEP_MODE.sv:198: FAIL: [REQ_SLEEP_MODE] WDT reset detected during sleep - WDT was not cleared on sleep entry
       Time: 575000 Scope: tb_REQ_SLEEP_MODE.check_wdt_cleared
