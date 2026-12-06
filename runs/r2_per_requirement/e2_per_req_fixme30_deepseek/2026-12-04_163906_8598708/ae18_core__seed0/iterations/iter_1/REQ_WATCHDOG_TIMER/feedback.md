### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test: wdt_cleared
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:270: FAIL: [REQ_WATCHDOG_TIMER] Testbench timeout
       Time: 10000000 Scope: tb_REQ_WATCHDOG_TIMER
