### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing WDT cleared by CLRWDT...
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:181: FAIL: [REQ_WATCHDOG_TIMER] WDT not cleared by CLRWDT - reset triggered
       Time: 176000 Scope: tb_REQ_WATCHDOG_TIMER.test_wdt_cleared
