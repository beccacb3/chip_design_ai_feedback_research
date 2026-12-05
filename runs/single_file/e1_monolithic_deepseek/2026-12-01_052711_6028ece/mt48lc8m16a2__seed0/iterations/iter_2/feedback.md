### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Initial Precharge all banks
at time        25 ns ERROR: tRAS violation during Precharge all bank
Test 1: Load Mode Register
at time        55 ns ERROR: tRC violation during Load Mode Register
Test 2: Activate bank 0
Test 3: Write data to bank 0
Test 4: Read data from bank 0
FATAL: /work/runs/e1_monolithic_deepseek/2026-12-01_052711_6028ece/mt48lc8m16a2__seed0/iterations/iter_2/testbench.sv:126: FAIL: Read mismatch. Bank=0 Col=0x000 Expected=0xa5a5 Got=0xzzzz
       Time: 176000 Scope: tb_mt48lc8m16a2.read_verify
