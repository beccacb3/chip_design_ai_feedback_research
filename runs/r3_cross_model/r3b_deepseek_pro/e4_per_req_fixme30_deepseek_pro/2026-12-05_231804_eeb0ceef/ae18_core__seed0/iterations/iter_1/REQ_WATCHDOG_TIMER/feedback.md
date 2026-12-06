### Requirement Group `[REQ_WATCHDOG_TIMER]`
Requirement: The core implements a programmable watchdog timer. The timer increments when enabled and is cleared by the CLRWDT instruction or when entering sleep mode. If the timer overflows, it triggers a system reset. The watchdog timer enable bit can be written via the WDTCON special function register.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
Starting REQ_WATCHDOG_TIMER tests
========================================
Running test: wdt_disabled
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_WATCHDOG_TIMER.sv:190: FAIL: [REQ_WATCHDOG_TIMER] wdt_disabled - wb_rst_o should be deasserted - wb_rst_o expected 0, got 1
       Time: 2295000 Scope: tb_REQ_WATCHDOG_TIMER.check_wb_rst_o
