### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wdt_disabled - Starting
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:278: FAIL: [REQ_WATCHDOG_TIMER] wdt_disabled - No reset expected when WDT disabled - Unexpected watchdog reset occurred
       Time: 2445000 Scope: tb_REQ_WATCHDOG_TIMER.check_no_reset
