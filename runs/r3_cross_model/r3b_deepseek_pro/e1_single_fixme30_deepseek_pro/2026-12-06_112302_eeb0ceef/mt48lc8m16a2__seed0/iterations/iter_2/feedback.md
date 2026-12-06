### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
mt48lc8m16a2 SDRAM Self-Checking Testbench
========================================
at time    200065 ns ERROR: tRP violation during Auto Refresh
at time    200075 ns ERROR: tRC violation during Auto Refresh
at time    200085 ns ERROR: tRC violation during Auto Refresh
at time    200095 ns ERROR: tRC violation during Auto Refresh
at time    200105 ns ERROR: tRC violation during Auto Refresh
at time    200115 ns ERROR: tRC violation during Auto Refresh
at time    200125 ns ERROR: tRC violation during Auto Refresh
at time    200135 ns ERROR: tRC violation during Auto Refresh
at time    200145 ns ERROR: tRC violation during Auto Refresh
at time    200155 ns ERROR: tRC violation during Auto Refresh
at time    200165 ns ERROR: tRC violation during Auto Refresh
at time    200175 ns ERROR: tRC violation during Auto Refresh
at time    200185 ns ERROR: tRC violation during Auto Refresh
at time    200195 ns ERROR: tRC violation during Auto Refresh
at time    200205 ns ERROR: tRC violation during Auto Refresh
at time    200215 ns ERROR: tRC violation during Auto Refresh
at time    200225 ns ERROR: tRC violation during Auto Refresh
at time    200235 ns ERROR: tRC violation during Auto Refresh
at time    200245 ns ERROR: tRC violation during Load Mode Register
at time    200255 ns ERROR: tRC violation during Load Mode Register
at time    200255 ns ERROR: tMRD violation during Load Mode Register
Test 1: Basic write and read
at time    200265 ns ERROR: tRC violation during Load Mode Register
at time    200265 ns ERROR: tMRD violation during Load Mode Register
at time    200275 ns ERROR: tRC violation during Load Mode Register
at time    200275 ns ERROR: tMRD violation during Load Mode Register
at time    200285 ns ERROR: tMRD violation during Activate bank = 0
at time    200285 ns ERROR: tRC violation during Activate bank = 0
at time    200295 ns ERROR: Bank 0 is not Precharged.
at time    200295 ns ERROR: tRC violation during Activate bank = 0
at time    200305 ns ERROR: Bank 0 is not Precharged.
at time    200315 ns ERROR: Bank 0 is not Precharged.
at time    200375 ns ERROR: tWR violation during Precharge bank 0
at time    200425 ns ERROR: tRP violation during Activate bank 0
at time    200435 ns ERROR: Bank 0 is not Precharged.
at time    200445 ns ERROR: Bank 0 is not Precharged.
at time    200455 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e1_single_fixme30_deepseek_pro/2026-12-06_112302_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_2/testbench.sv:212: FAIL: Test 1, Cycle 1 - DQ mismatch. Expected 0xa5a5, got 0xzzzz
       Time: 200491000 Scope: tb_mt48lc8m16a2.check_dq_output
