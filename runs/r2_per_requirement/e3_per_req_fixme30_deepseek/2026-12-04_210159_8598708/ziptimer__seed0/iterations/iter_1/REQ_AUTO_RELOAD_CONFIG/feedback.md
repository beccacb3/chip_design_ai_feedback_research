### Requirement Group `[REQ_AUTO_RELOAD_CONFIG]`
Requirement: Configures the auto-reload feature. When RELOADABLE is enabled, the auto-reload flag is
updated from the most significant bit of the written data on every write operation.
The reload value is captured when a write operation sets the auto-reload flag and writes
a non-zero timer value. When RELOADABLE is disabled, auto-reload is permanently disabled
and the reload value is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:81: FAIL: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write_zero_value: reload value mismatch. Expected 42, got 0
       Time: 165000 Scope: tb_REQ_AUTO_RELOAD_CONFIG.check_auto_reload
