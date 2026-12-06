### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
=== Test 1: sleep_entered ===
PASS: sleep_entered - Core stopped fetching instructions after SLEEP
=== Test 2: sleep_state ===
PASS: sleep_state - Core remained in sleep state without interrupts
=== Test 3: wake_from_sleep_high ===
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:274: FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: Core did not wake from sleep on high-priority interrupt. Fetches before: 0, after: 0
       Time: 1695000 Scope: tb_REQ_SLEEP_MODE
