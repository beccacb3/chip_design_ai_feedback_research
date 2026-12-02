### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Basic write/read in Bank 0
Test 2: Write/read in all banks
Test 3: Multiple rows in same bank
at time       865 ns ERROR: tRAS violation during Precharge bank 0
at time       865 ns ERROR: tWR violation during Precharge bank 0
Test 4: Data mask functionality
ERROR: Masked write - byte 1 - Expected: 0000, Actual: xxxx
FATAL: /Users/yeshulokesh/Desktop/chip_design_ai_feedback_research/runs/e1_monolithic_deepseek/2026-11-30_131740_6f57b7f/mt48lc8m16a2__seed0/iterations/iter_3/testbench.sv:171: FAIL: Masked write - byte 1
       Time: 1186000  Scope: tb_mt48lc8m16a2.check_value
