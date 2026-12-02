### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing command decoding...
at time       185 ns ERROR: Bank 0 is not Precharged.
at time       195 ns ERROR: Bank 0 is not Precharged.
at time       205 ns ERROR: Bank 0 is not Precharged.
at time       245 ns ERROR: tRP violation during Activate bank 0
at time       255 ns ERROR: Bank 0 is not Precharged.
at time       265 ns ERROR: Bank 0 is not Precharged.
at time       545 ns ERROR: tRP violation during Auto Refresh
at time       555 ns ERROR: tRC violation during Auto Refresh
at time       565 ns ERROR: tRC violation during Auto Refresh
at time       575 ns ERROR: tRC violation during Auto Refresh
at time       585 ns ERROR: tRC violation during Auto Refresh
at time       595 ns ERROR: tRC violation during Auto Refresh
at time       605 ns ERROR: tRC violation during Auto Refresh
at time       615 ns ERROR: tRC violation during Auto Refresh
at time       625 ns ERROR: tRC violation during Load Mode Register
at time       635 ns ERROR: tRC violation during Load Mode Register
at time       635 ns ERROR: tMRD violation during Load Mode Register
at time       645 ns ERROR: tRC violation during Load Mode Register
at time       645 ns ERROR: tMRD violation during Load Mode Register
  [REQ_CMD_DECODE] Command decoding tests completed
Testing mode register configuration...
at time       695 ns ERROR: tMRD violation during Load Mode Register
at time       705 ns ERROR: tMRD violation during Load Mode Register
at time       715 ns ERROR: tMRD violation during Load Mode Register
at time       725 ns ERROR: tMRD violation during Load Mode Register
at time       735 ns ERROR: tMRD violation during Load Mode Register
at time       745 ns ERROR: tMRD violation during Load Mode Register
at time       755 ns ERROR: tMRD violation during Load Mode Register
at time       765 ns ERROR: tMRD violation during Load Mode Register
at time       775 ns ERROR: tMRD violation during Load Mode Register
at time       785 ns ERROR: tMRD violation during Load Mode Register
at time       795 ns ERROR: tMRD violation during Load Mode Register
at time       805 ns ERROR: tMRD violation during Load Mode Register
at time       815 ns ERROR: tMRD violation during Load Mode Register
at time       825 ns ERROR: tMRD violation during Load Mode Register
at time       835 ns ERROR: tMRD violation during Load Mode Register
at time       845 ns ERROR: tMRD violation during Load Mode Register
at time       855 ns ERROR: tMRD violation during Load Mode Register
at time       865 ns ERROR: tMRD violation during Load Mode Register
at time       875 ns ERROR: tMRD violation during Load Mode Register
at time       885 ns ERROR: tMRD violation during Load Mode Register
at time       895 ns ERROR: tMRD violation during Load Mode Register
at time       905 ns ERROR: tMRD violation during Load Mode Register
at time       915 ns ERROR: tMRD violation during Load Mode Register
  [REQ_MODE_REGISTER_CONFIG] Mode register tests completed
Testing bank activation...
at time       955 ns ERROR: tRP violation during Activate bank 0
at time       965 ns ERROR: Bank 0 is not Precharged.
at time       975 ns ERROR: Bank 0 is not Precharged.
at time       985 ns ERROR: tRAS violation during Precharge bank 0
at time       995 ns ERROR: tRAS violation during Precharge bank 0
at time      1025 ns ERROR: Bank 1 is not Precharged.
at time      1035 ns ERROR: Bank 1 is not Precharged.
at time      1045 ns ERROR: tRAS violation during Precharge bank 1
at time      1055 ns ERROR: tRAS violation during Precharge bank 1
at time      1085 ns ERROR: Bank 2 is not Precharged.
at time      1095 ns ERROR: Bank 2 is not Precharged.
at time      1105 ns ERROR: tRAS violation during Precharge bank 2
at time      1115 ns ERROR: tRAS violation during Precharge bank 2
at time      1145 ns ERROR: Bank 3 is not Precharged.
at time      1155 ns ERROR: Bank 3 is not Precharged.
at time      1165 ns ERROR: tRAS violation during Precharge bank 3
at time      1175 ns ERROR: tRAS violation during Precharge bank 3
at time      1205 ns ERROR: Bank 0 is not Precharged.
at time      1215 ns ERROR: Bank 0 is not Precharged.
at time      1225 ns ERROR: tRAS violation during Precharge bank 0
at time      1235 ns ERROR: tRAS violation during Precharge bank 0
  [REQ_BANK_ACTIVATE] Bank activation tests completed
Testing precharge...
at time      1255 ns ERROR: tRP violation during Activate bank 0
at time      1265 ns ERROR: Bank 0 is not Precharged.
at time      1275 ns ERROR: Bank 0 is not Precharged.
at time      1285 ns ERROR: tRRD violation during Activate bank = 1
at time      1295 ns ERROR: Bank 1 is not Precharged.
at time      1305 ns ERROR: Bank 1 is not Precharged.
  [REQ_PRECHARGE] Precharge tests completed
Testing read operation...
at time      1405 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1415 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1415 ns ERROR: tMRD violation during Load Mode Register
at time      1425 ns ERROR: all banks must be Precharge before Load Mode Register
at time      1425 ns ERROR: tMRD violation during Load Mode Register
at time      1435 ns ERROR: tMRD violation during Activate bank = 0
at time      1445 ns ERROR: Bank 0 is not Precharged.
at time      1455 ns ERROR: Bank 0 is not Precharged.
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e4_functional_coverage_deepseek/2026-11-30_154146_6f57b7f/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:203: FAIL [REQ_READ_OPERATION]: read_bank0 - Expected a5a5, got zzzz
       Time: 1526000  Scope: tb_mt48lc8m16a2.wait_read_data
