### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### compile feedback
Compilation failed:
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:155: warning: task definition for "test_activate_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:164: warning: task definition for "test_auto_refresh_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:170: warning: task definition for "test_burst_terminate_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:176: warning: task definition for "test_load_mode_register_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:183: warning: task definition for "test_precharge_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:192: warning: task definition for "test_read_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:199: warning: task definition for "test_write_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:206: warning: task definition for "test_nop_command" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:212: warning: task definition for "test_chip_deselected" has an empty port declaration list!
/work/runs/e3_per_req_fixme30_deepseek/2026-12-04_210159_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:39: error: Dq Unable to assign to unresolved wires.
1 error(s) during elaboration.
