### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: tRAS violation during Precharge all bank
at time        35 ns ERROR: tRAS violation during Precharge all bank
at time        85 ns ERROR: Bank 0 is not Precharged.
at time        95 ns ERROR: Bank 0 is not Precharged.
at time       105 ns ERROR: tRAS violation during Precharge bank 0
at time       115 ns ERROR: tRAS violation during Precharge bank 0
at time       165 ns ERROR: tRP violation during Activate bank 0
at time       175 ns ERROR: Bank 0 is not Precharged.
at time       185 ns ERROR: Bank 0 is not Precharged.
at time       205 ns ERROR: tRAS violation during Precharge all bank
at time       245 ns ERROR: tMRD violation during Activate bank = 0
at time       255 ns ERROR: Bank 0 is not Precharged.
at time       265 ns ERROR: Bank 0 is not Precharged.
at time       285 ns ERROR: tRAS violation during Precharge all bank
at time       285 ns ERROR: tWR violation during Precharge all bank
at time       375 ns ERROR: tRP violation during Auto Refresh
at time       385 ns ERROR: tRC violation during Auto Refresh
at time       395 ns ERROR: tRC violation during Load Mode Register
at time       435 ns ERROR: tRC violation during Load Mode Register
at time       455 ns ERROR: tRP violation during Activate bank 1
at time       465 ns ERROR: Bank 1 is not Precharged.
at time       475 ns ERROR: all banks must be Precharge before Load Mode Register
[REQ_MODE_REGISTER_CONFIG] Mode register configuration tests completed
at time       485 ns ERROR: all banks must be Precharge before Load Mode Register
at time       485 ns ERROR: tMRD violation during Load Mode Register
[REQ_CMD_DECODE] Command decoding tests completed
at time       515 ns ERROR: Bank 2 is not Precharged.
at time       525 ns ERROR: Bank 2 is not Precharged.
at time       535 ns ERROR: Bank 2 is not Precharged.
at time       545 ns ERROR: Bank 2 is not Precharged.
at time       555 ns ERROR: tRRD violation during Activate bank = 3
at time       565 ns ERROR: Bank 3 is not Precharged.
at time       575 ns ERROR: Bank 3 is not Precharged.
at time       585 ns ERROR: tRRD violation during Activate bank = 0
at time       595 ns ERROR: Bank 0 is not Precharged.
at time       605 ns ERROR: tRAS violation during Precharge all bank
at time       615 ns ERROR: tRAS violation during Precharge all bank
at time       625 ns ERROR: tRAS violation during Precharge all bank
[REQ_BANK_ACTIVATE] Bank activation tests completed
at time       675 ns ERROR: Bank 1 is not Precharged.
at time       685 ns ERROR: Bank 1 is not Precharged.
at time       695 ns ERROR: tRAS violation during Precharge bank 1
at time       705 ns ERROR: tRAS violation during Precharge bank 1
at time       735 ns ERROR: Bank 2 is not Precharged.
at time       745 ns ERROR: Bank 2 is not Precharged.
at time       755 ns ERROR: tRAS violation during Precharge bank 2
at time       765 ns ERROR: tRAS violation during Precharge bank 2
at time       795 ns ERROR: Bank 3 is not Precharged.
at time       805 ns ERROR: tRAS violation during Precharge all bank
at time       815 ns ERROR: tRAS violation during Precharge bank 3
at time       825 ns ERROR: tRAS violation during Precharge bank 3
at time       845 ns ERROR: tMRD violation during Activate bank = 0
at time       855 ns ERROR: Bank 0 is not Precharged.
at time       865 ns ERROR: Bank 0 is not Precharged.
[REQ_PRECHARGE] Precharge tests completed
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e3_req_code_coverage_deepseek/2026-11-30_144158_6f57b7f/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:287: [REQ_READ_OPERATION] FAIL: Read data mismatch. Expected A5A5, got zzzz
       Time: 956000  Scope: tb_mt48lc8m16a2
