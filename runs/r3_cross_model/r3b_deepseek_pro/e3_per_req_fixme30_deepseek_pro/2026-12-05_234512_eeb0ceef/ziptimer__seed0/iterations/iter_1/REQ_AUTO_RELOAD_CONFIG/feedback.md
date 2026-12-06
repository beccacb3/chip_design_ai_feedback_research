### Requirement Group `[REQ_AUTO_RELOAD_CONFIG]`
Requirement: Configures the auto-reload feature. When RELOADABLE is enabled, the auto-reload flag is
updated from the most significant bit of the written data on every write operation.
The reload value is captured when a write operation sets the auto-reload flag and writes
a non-zero timer value. When RELOADABLE is disabled, auto-reload is permanently disabled
and the reload value is zero.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:103: warning: task definition for "apply_reset" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:117: warning: task definition for "check_non_reloadable_disabled" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:241: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:241: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:267: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:267: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:283: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:283: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:289: syntax error
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:289: error: Syntax error in task arguments.
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:160: warning: task definition for "test_reload_enabled_write" has an empty port declaration list!
/work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/ziptimer__seed0/iterations/iter_0/req_tbs/tb_REQ_AUTO_RELOAD_CONFIG.sv:306: warning: task definition for "test_reload_disabled_write" has an empty port declaration list!
