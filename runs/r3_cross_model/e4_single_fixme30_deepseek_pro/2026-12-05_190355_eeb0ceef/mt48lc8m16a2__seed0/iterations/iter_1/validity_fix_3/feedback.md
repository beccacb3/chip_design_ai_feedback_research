### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
========================================
mt48lc8m16a2 Self-Checking Testbench
========================================
[REQ_CMD_DECODE] Testing command decoding...
at time       215 ns ERROR: All banks must be Precharge before Auto Refresh
at time       305 ns ERROR: all banks must be Precharge before Load Mode Register
[REQ_CMD_DECODE] Command decoding tests passed.
[REQ_MODE_REGISTER_CONFIG] Testing mode register configuration...
at time       475 ns ERROR: all banks must be Precharge before Load Mode Register
at time       495 ns ERROR: all banks must be Precharge before Load Mode Register
at time       515 ns ERROR: all banks must be Precharge before Load Mode Register
at time       535 ns ERROR: all banks must be Precharge before Load Mode Register
at time       555 ns ERROR: all banks must be Precharge before Load Mode Register
at time       575 ns ERROR: all banks must be Precharge before Load Mode Register
FATAL: /work/runs/r3_cross_model/e4_single_fixme30_deepseek_pro/2026-12-05_190355_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:493: FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 8 not configured correctly. Expected=8, Got=0
       Time: 585000 Scope: tb_mt48lc8m16a2.test_mode_register_config
