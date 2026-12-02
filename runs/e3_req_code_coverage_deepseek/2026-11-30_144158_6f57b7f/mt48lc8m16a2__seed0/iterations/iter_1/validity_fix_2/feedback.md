### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        45 ns ERROR: Bank 0 is not Precharged.
at time        45 ns ERROR: tRC violation during Activate bank = 0
at time        55 ns ERROR: Bank 0 is not Precharged.
at time        55 ns ERROR: tRC violation during Activate bank = 0
at time        85 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time        95 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       105 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       115 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       135 ns ERROR: all banks must be Precharge before Load Mode Register
at time       145 ns ERROR: All banks must be Precharge before Auto Refresh
at time       155 ns ERROR: tRC violation during Auto Refresh
at time       155 ns ERROR: All banks must be Precharge before Auto Refresh
at time       165 ns ERROR: all banks must be Precharge before Load Mode Register
at time       165 ns ERROR: tRC violation during Load Mode Register
[REQ_CMD_DECODE] Command decoding tests completed
at time       205 ns ERROR: tRC violation during Load Mode Register
at time       215 ns ERROR: tRC violation during Load Mode Register
at time       215 ns ERROR: tMRD violation during Load Mode Register
at time       225 ns ERROR: tMRD violation during Load Mode Register
at time       235 ns ERROR: tMRD violation during Activate bank = 1
at time       245 ns ERROR: tRAS violation during Precharge all bank
at time       255 ns ERROR: tRAS violation during Precharge all bank
at time       265 ns ERROR: tRP violation during Activate bank 2
at time       275 ns ERROR: all banks must be Precharge before Load Mode Register
at time       285 ns ERROR: all banks must be Precharge before Load Mode Register
at time       285 ns ERROR: tMRD violation during Load Mode Register
at time       295 ns ERROR: tMRD violation during Activate bank = 3
at time       315 ns ERROR: tRAS violation during Precharge all bank
at time       325 ns ERROR: tRP violation during Activate bank 0
at time       345 ns ERROR: all banks must be Precharge before Load Mode Register
at time       355 ns ERROR: all banks must be Precharge before Load Mode Register
at time       355 ns ERROR: tMRD violation during Load Mode Register
[REQ_BANK_ACTIVATE] Bank activation tests completed
at time       425 ns ERROR: tMRD violation during Activate bank = 0
at time       435 ns ERROR: all banks must be Precharge before Load Mode Register
at time       445 ns ERROR: all banks must be Precharge before Load Mode Register
at time       445 ns ERROR: tMRD violation during Load Mode Register
at time       455 ns ERROR: tMRD violation during Activate bank = 1
at time       465 ns ERROR: Bank 0 is not Precharged.
at time       465 ns ERROR: tRRD violation during Activate bank = 0
at time       475 ns ERROR: Bank 0 is not Precharged.
at time       495 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       505 ns ERROR: Bank 1 is not Precharged.
[REQ_PRECHARGE] Precharge tests completed
at time       515 ns ERROR: Bank 1 is not Precharged.
at time       535 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       545 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       565 ns ERROR: tMRD violation during Load Mode Register
at time       575 ns ERROR: Cannot Read or Write - Bank 1 is not Activated
at time       585 ns ERROR: Cannot Read or Write - Bank 1 is not Activated
[REQ_MODE_REGISTER_CONFIG] Mode register configuration tests completed
at time       595 ns ERROR: Cannot Read or Write - Bank 1 is not Activated
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e3_req_code_coverage_deepseek/2026-11-30_144158_6f57b7f/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:256: [REQ_READ_OPERATION] FAIL: Read data mismatch. Expected A5A5, got zzzz
       Time: 596000  Scope: tb_mt48lc8m16a2
