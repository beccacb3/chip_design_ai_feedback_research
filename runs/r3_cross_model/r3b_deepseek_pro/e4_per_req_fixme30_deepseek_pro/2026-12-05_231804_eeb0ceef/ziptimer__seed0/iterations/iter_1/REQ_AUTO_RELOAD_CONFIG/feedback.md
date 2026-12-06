### Requirement Group `[REQ_AUTO_RELOAD_CONFIG]`
Requirement: Configures the auto-reload feature. When RELOADABLE is enabled, the auto-reload flag is
updated from the most significant bit of the written data on every write operation.
The reload value is captured when a write operation sets the auto-reload flag and writes
a non-zero timer value. When RELOADABLE is disabled, auto-reload is permanently disabled
and the reload value is zero.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Running reload_enabled_write test...
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:160: FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after reload exceeds initial value. Got: 0x80000007
       Time: 310000 Scope: tb_REQ_AUTO_RELOAD_CONFIG.$unm_blk_6
