### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        65 ns ERROR: all banks must be Precharge before Load Mode Register
at time        65 ns ERROR: tRC violation during Load Mode Register
at time        65 ns ERROR: tMRD violation during Load Mode Register
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_MODE_REGISTER_CONFIG.sv:115: FAIL: [REQ_MODE_REGISTER_CONFIG] load_mode_register_all_banks_precharged - Mode register mismatch. Expected: 020, Got: xxx
       Time: 96000 Scope: tb_REQ_MODE_REGISTER_CONFIG.check_mode_register
