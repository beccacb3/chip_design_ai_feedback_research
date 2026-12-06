### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: WDT write enable
Test 2: WDT enabled
Test 3: WDT cleared by CLRWDT
Test 4: WDT disabled
Test 5: WDT overflow
Test 6: WDT cleared by sleep mode
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:158: FAIL: [REQ_WATCHDOG_TIMER] PD flag mismatch: expected 1, got 0
       Time: 135000 Scope: tb_REQ_WATCHDOG_TIMER.check_pd_flag
