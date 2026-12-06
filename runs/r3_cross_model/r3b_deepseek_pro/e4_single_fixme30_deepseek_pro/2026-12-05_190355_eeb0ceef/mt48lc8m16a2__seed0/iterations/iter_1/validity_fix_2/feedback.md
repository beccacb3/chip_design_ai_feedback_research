### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
mt48lc8m16a2 Self-Checking Testbench
========================================
[REQ_CMD_DECODE] Testing command decoding...
at time        25 ns ERROR: Bank 0 is not Precharged.
at time        25 ns ERROR: tRC violation during Activate bank = 0
at time        85 ns ERROR: All banks must be Precharge before Auto Refresh
at time       115 ns ERROR: all banks must be Precharge before Load Mode Register
at time       115 ns ERROR: tRC violation during Load Mode Register
at time       145 ns ERROR: tRC violation during Activate bank = 0
at time       185 ns ERROR: tRAS violation during Precharge bank 0
[REQ_CMD_DECODE] Command decoding tests passed.
[REQ_MODE_REGISTER_CONFIG] Testing mode register configuration...
at time       245 ns ERROR: all banks must be Precharge before Load Mode Register
at time       275 ns ERROR: all banks must be Precharge before Load Mode Register
at time       305 ns ERROR: all banks must be Precharge before Load Mode Register
at time       335 ns ERROR: all banks must be Precharge before Load Mode Register
at time       365 ns ERROR: all banks must be Precharge before Load Mode Register
at time       395 ns ERROR: all banks must be Precharge before Load Mode Register
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:450: FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 8 not configured correctly. Expected=8, Got=0
       Time: 415000 Scope: tb_mt48lc8m16a2.test_mode_register_config
