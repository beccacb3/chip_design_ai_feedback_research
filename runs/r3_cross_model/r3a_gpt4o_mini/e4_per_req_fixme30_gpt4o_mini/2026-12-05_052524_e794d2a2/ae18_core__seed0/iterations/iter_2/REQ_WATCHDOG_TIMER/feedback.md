### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:99: FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be enabled.
       Time: 2590000 Scope: tb_REQ_WATCHDOG_TIMER.test_wdt_enabled
