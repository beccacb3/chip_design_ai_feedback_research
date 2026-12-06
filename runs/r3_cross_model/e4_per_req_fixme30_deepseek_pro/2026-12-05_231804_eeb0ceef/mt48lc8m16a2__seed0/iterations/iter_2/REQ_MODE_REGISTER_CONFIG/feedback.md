### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time      2045 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2125 ns ERROR: All banks must be Precharge before Auto Refresh
at time      2205 ns ERROR: all banks must be Precharge before Load Mode Register
TEST: load_mode_register_all_banks_precharged
at time      2275 ns ERROR: all banks must be Precharge before Load Mode Register
at time      2415 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:248: FAIL: [REQ_MODE_REGISTER_CONFIG] load_mode_register_all_banks_precharged: Expected 16'hAAAA, got zzzz
       Time: 2475000 Scope: tb_REQ_MODE_REGISTER_CONFIG.test_load_mode_register_all_banks_precharged
