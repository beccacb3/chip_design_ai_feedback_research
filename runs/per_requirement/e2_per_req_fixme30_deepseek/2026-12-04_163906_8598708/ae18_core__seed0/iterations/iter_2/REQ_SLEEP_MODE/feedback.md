### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing sleep_entered...
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/ae18_core__seed0/iterations/iter_1/req_tbs/tb_REQ_SLEEP_MODE.sv:151: FAIL: [REQ_SLEEP_MODE] Timeout waiting for instruction fetch
       Time: 1065000 Scope: tb_REQ_SLEEP_MODE.wait_for_fetch
