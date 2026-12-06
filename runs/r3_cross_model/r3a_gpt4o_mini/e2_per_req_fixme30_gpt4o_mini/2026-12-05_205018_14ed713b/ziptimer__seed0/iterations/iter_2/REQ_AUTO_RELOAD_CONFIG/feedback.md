### Requirement Group `[REQ_AUTO_RELOAD_CONFIG]`
Requirement: Configures the auto-reload feature. When RELOADABLE is enabled, the auto-reload flag is
updated from the most significant bit of the written data on every write operation.
The reload value is captured when a write operation sets the auto-reload flag and writes
a non-zero timer value. When RELOADABLE is disabled, auto-reload is permanently disabled
and the reload value is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/ziptimer__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:84: FAIL: [REQ_AUTO_RELOAD_CONFIG] Acknowledgment not received for reload_enabled_write
       Time: 60000 Scope: tb_REQ_AUTO_RELOAD_CONFIG.reload_enabled_write
