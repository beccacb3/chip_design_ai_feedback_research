### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
[TEST] Starting sleep_entered test
[PASS] sleep_entered - Core entered sleep mode after SLEEP instruction
[TEST] Starting sleep_state test
[PASS] sleep_state - Core stopped fetching instructions in sleep mode
[TEST] Starting wake_from_sleep_high test
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:306: FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high - Core did not wake from sleep on high-priority interrupt
       Time: 1545000 Scope: tb_REQ_SLEEP_MODE
