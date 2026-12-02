### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing command decoding...
at time        45 ns ERROR: Bank 0 is not Precharged.
at time        45 ns ERROR: tRC violation during Activate bank = 0
at time        65 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time        75 ns ERROR: Cannot Read or Write - Bank 0 is not Activated
at time       105 ns ERROR: tRC violation during Load Mode Register
  [REQ_CMD_DECODE] Command decoding tests completed
Testing mode register configuration...
at time       145 ns ERROR: tRC violation during Load Mode Register
at time       155 ns ERROR: tRC violation during Load Mode Register
at time       155 ns ERROR: tMRD violation during Load Mode Register
at time       165 ns ERROR: tMRD violation during Load Mode Register
at time       175 ns ERROR: tMRD violation during Load Mode Register
at time       185 ns ERROR: tMRD violation during Load Mode Register
at time       195 ns ERROR: tMRD violation during Load Mode Register
at time       205 ns ERROR: tMRD violation during Load Mode Register
at time       215 ns ERROR: tMRD violation during Load Mode Register
at time       225 ns ERROR: tMRD violation during Load Mode Register
at time       235 ns ERROR: tMRD violation during Load Mode Register
at time       245 ns ERROR: tMRD violation during Load Mode Register
at time       255 ns ERROR: tMRD violation during Load Mode Register
at time       265 ns ERROR: tMRD violation during Load Mode Register
at time       275 ns ERROR: tMRD violation during Load Mode Register
at time       285 ns ERROR: tMRD violation during Load Mode Register
at time       295 ns ERROR: tMRD violation during Load Mode Register
at time       305 ns ERROR: tMRD violation during Load Mode Register
at time       315 ns ERROR: tMRD violation during Load Mode Register
at time       325 ns ERROR: tMRD violation during Load Mode Register
at time       335 ns ERROR: tMRD violation during Load Mode Register
at time       345 ns ERROR: tMRD violation during Load Mode Register
at time       355 ns ERROR: tMRD violation during Load Mode Register
at time       365 ns ERROR: tMRD violation during Load Mode Register
at time       375 ns ERROR: tMRD violation during Load Mode Register
  [REQ_MODE_REGISTER_CONFIG] Mode register tests completed
Testing bank activation...
at time       415 ns ERROR: tRP violation during Activate bank 0
at time       425 ns ERROR: Bank 0 is not Precharged.
at time       435 ns ERROR: Bank 0 is not Precharged.
at time       445 ns ERROR: tRRD violation during Activate bank = 1
at time       455 ns ERROR: Bank 1 is not Precharged.
at time       465 ns ERROR: Bank 1 is not Precharged.
at time       475 ns ERROR: tRRD violation during Activate bank = 2
at time       485 ns ERROR: Bank 2 is not Precharged.
at time       495 ns ERROR: Bank 2 is not Precharged.
at time       505 ns ERROR: tRRD violation during Activate bank = 3
at time       515 ns ERROR: Bank 3 is not Precharged.
at time       525 ns ERROR: Bank 3 is not Precharged.
at time       535 ns ERROR: Bank 0 is not Precharged.
at time       535 ns ERROR: tRRD violation during Activate bank = 0
at time       545 ns ERROR: Bank 0 is not Precharged.
at time       555 ns ERROR: Bank 0 is not Precharged.
  [REQ_BANK_ACTIVATE] Bank activation tests completed
Testing precharge...
at time       565 ns ERROR: Bank 0 is not Precharged.
at time       575 ns ERROR: Bank 0 is not Precharged.
at time       585 ns ERROR: Bank 0 is not Precharged.
at time       595 ns ERROR: Bank 1 is not Precharged.
at time       595 ns ERROR: tRRD violation during Activate bank = 1
at time       605 ns ERROR: Bank 1 is not Precharged.
at time       615 ns ERROR: Bank 1 is not Precharged.
  [REQ_PRECHARGE] Precharge tests completed
Testing read operation...
at time       715 ns ERROR: all banks must be Precharge before Load Mode Register
at time       725 ns ERROR: all banks must be Precharge before Load Mode Register
at time       725 ns ERROR: tMRD violation during Load Mode Register
at time       735 ns ERROR: all banks must be Precharge before Load Mode Register
at time       735 ns ERROR: tMRD violation during Load Mode Register
at time       745 ns ERROR: tMRD violation during Activate bank = 0
at time       755 ns ERROR: Bank 0 is not Precharged.
at time       765 ns ERROR: Bank 0 is not Precharged.
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e4_functional_coverage_deepseek/2026-11-30_154146_6f57b7f/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:150: FAIL [REQ_READ_OPERATION]: read_bank0 - Expected a5a5, got zzzz
       Time: 836000  Scope: tb_mt48lc8m16a2.wait_read_data
