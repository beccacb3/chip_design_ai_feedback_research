### Requirement Group `[REQ_CMD_DECODE]`
Requirement: The module decodes SDRAM commands from the combination of chip select, row address strobe,
column address strobe, and write enable signals. Each command (activate, auto-refresh,
burst terminate, load mode register, precharge, read, write) is recognized when the
corresponding control signal combination is asserted. This requirement verifies that
command decoding produces the correct internal command enables for each valid command.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       185 ns ERROR: all banks must be Precharge before Load Mode Register
at time       195 ns ERROR: all banks must be Precharge before Load Mode Register
at time       195 ns ERROR: tMRD violation during Load Mode Register
at time       205 ns ERROR: all banks must be Precharge before Load Mode Register
at time       205 ns ERROR: tMRD violation during Load Mode Register
at time       215 ns ERROR: tMRD violation during Activate bank = 0
at time       225 ns ERROR: Bank 0 is not Precharged.
at time       235 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_CMD_DECODE.sv:212: FAIL: [REQ_CMD_DECODE] ACTIVATE: Expected 16'hABCD, got 16'hzzzz
       Time: 295000 Scope: tb_REQ_CMD_DECODE.$unm_blk_149
