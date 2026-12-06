### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing Activate command...
at time        55 ns ERROR: Bank 1 is not Precharged.
at time        55 ns ERROR: tRC violation during Activate bank = 1
at time        65 ns ERROR: Bank 1 is not Precharged.
at time        65 ns ERROR: tRC violation during Activate bank = 1
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_CMD_DECODE.sv:116: FAIL: [REQ_CMD_DECODE] Activate command not decoded correctly. Expected 4'b0011, got 0001
       Time: 66000 Scope: tb_REQ_CMD_DECODE.check_command
