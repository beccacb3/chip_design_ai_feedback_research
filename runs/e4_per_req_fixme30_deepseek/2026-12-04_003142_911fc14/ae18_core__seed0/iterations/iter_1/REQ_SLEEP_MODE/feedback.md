### Requirement Group `[REQ_SLEEP_MODE]`
Requirement: The core can enter sleep mode via the SLEEP instruction. In sleep mode, the core stops fetching instructions. The watchdog timer is cleared when entering sleep. The core wakes from sleep on an interrupt request.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/ae18_core__seed0/iterations/iter_0/req_tbs/tb_REQ_SLEEP_MODE.sv:176: FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: FSM state mismatch. Expected 0, got 3
       Time: 455000 Scope: tb_REQ_SLEEP_MODE.check_fsm_state
