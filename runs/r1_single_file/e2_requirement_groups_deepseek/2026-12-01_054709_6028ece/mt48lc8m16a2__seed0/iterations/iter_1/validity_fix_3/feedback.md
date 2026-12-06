### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Testing command decoding [REQ_CMD_DECODE]
at time        15 ns ERROR: tRAS violation during Precharge bank 0
at time        25 ns ERROR: tRAS violation during Precharge bank 0
at time        35 ns ERROR: tRAS violation during Precharge bank 0
at time        85 ns ERROR: tRP violation during Activate bank 0
at time        95 ns ERROR: tRAS violation during Precharge bank 0
at time       105 ns ERROR: tRAS violation during Precharge bank 0
at time       115 ns ERROR: tRAS violation during Precharge bank 0
at time       125 ns ERROR: tRAS violation during Precharge bank 0
at time       135 ns ERROR: all banks must be Precharge before Load Mode Register
at time       145 ns ERROR: tMRD violation during Activate bank = 0
at time       155 ns ERROR: Bank 0 is not Precharged.
at time       165 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e2_requirement_groups_deepseek/2026-12-01_054709_6028ece/mt48lc8m16a2__seed0/iterations/iter_1/testbench.sv:237: FAIL [REQ_CMD_DECODE]: Read command not decoded correctly
       Time: 236000 Scope: tb_mt48lc8m16a2.test_command_decode
