### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Initializing SDRAM...
at time       135 ns ERROR: tRP violation during Auto Refresh
at time       135 ns ERROR: All banks must be Precharge before Auto Refresh
at time       145 ns ERROR: tRC violation during Auto Refresh
at time       145 ns ERROR: All banks must be Precharge before Auto Refresh
at time       155 ns ERROR: tRC violation during Auto Refresh
at time       155 ns ERROR: All banks must be Precharge before Auto Refresh
at time       165 ns ERROR: tRC violation during Auto Refresh
at time       165 ns ERROR: All banks must be Precharge before Auto Refresh
at time       175 ns ERROR: tRC violation during Auto Refresh
at time       175 ns ERROR: All banks must be Precharge before Auto Refresh
at time       185 ns ERROR: tRC violation during Auto Refresh
at time       185 ns ERROR: All banks must be Precharge before Auto Refresh
at time       195 ns ERROR: tRC violation during Auto Refresh
at time       195 ns ERROR: All banks must be Precharge before Auto Refresh
at time       205 ns ERROR: tRC violation during Auto Refresh
at time       205 ns ERROR: All banks must be Precharge before Auto Refresh
at time       215 ns ERROR: tRC violation during Auto Refresh
at time       215 ns ERROR: All banks must be Precharge before Auto Refresh
at time       225 ns ERROR: tRC violation during Auto Refresh
at time       225 ns ERROR: All banks must be Precharge before Auto Refresh
at time       235 ns ERROR: tRC violation during Auto Refresh
at time       235 ns ERROR: All banks must be Precharge before Auto Refresh
at time       245 ns ERROR: tRC violation during Auto Refresh
at time       245 ns ERROR: All banks must be Precharge before Auto Refresh
at time       255 ns ERROR: tRC violation during Auto Refresh
at time       255 ns ERROR: All banks must be Precharge before Auto Refresh
at time       265 ns ERROR: tRC violation during Auto Refresh
at time       265 ns ERROR: All banks must be Precharge before Auto Refresh
at time       275 ns ERROR: tRC violation during Auto Refresh
at time       275 ns ERROR: All banks must be Precharge before Auto Refresh
at time       285 ns ERROR: tRC violation during Auto Refresh
at time       285 ns ERROR: All banks must be Precharge before Auto Refresh
at time       295 ns ERROR: all banks must be Precharge before Load Mode Register
at time       295 ns ERROR: tRC violation during Load Mode Register
at time       305 ns ERROR: all banks must be Precharge before Load Mode Register
at time       305 ns ERROR: tRC violation during Load Mode Register
at time       305 ns ERROR: tMRD violation during Load Mode Register
Initialization complete.
Testing Activate command...
at time       345 ns ERROR: tRP violation during Activate bank 0
at time       345 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_CMD_DECODE.sv:161: FAIL: [REQ_CMD_DECODE] Activate command decode: Command[0] expected 0011, got 0001
       Time: 346000 Scope: tb_REQ_CMD_DECODE.check_command_reg
