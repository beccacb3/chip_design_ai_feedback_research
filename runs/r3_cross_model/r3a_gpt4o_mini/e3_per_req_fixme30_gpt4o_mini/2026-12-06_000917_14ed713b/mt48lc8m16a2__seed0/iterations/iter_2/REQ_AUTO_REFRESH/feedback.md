### Requirement Group `[REQ_AUTO_REFRESH]`
Requirement: The SDRAM must recognize auto-refresh commands and support refresh operation subject to bank state and timing constraints.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: Bank 1 is not Precharged.
at time        25 ns ERROR: tRC violation during Activate bank = 1
at time        35 ns ERROR: Bank 2 is not Precharged.
at time        35 ns ERROR: tRRD violation during Activate bank = 2
at time        35 ns ERROR: tRC violation during Activate bank = 2
at time        45 ns ERROR: Bank 3 is not Precharged.
at time        45 ns ERROR: tRRD violation during Activate bank = 3
at time        45 ns ERROR: tRC violation during Activate bank = 3
at time        55 ns ERROR: Bank 3 is not Precharged.
at time        55 ns ERROR: tRC violation during Activate bank = 3
at time        75 ns ERROR: Bank 3 is not Precharged.
at time        95 ns ERROR: Bank 0 is not Precharged.
at time       115 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_AUTO_REFRESH.sv:124: FAIL: [REQ_AUTO_REFRESH] Refresh failed with inactive bank.
       Time: 125000 Scope: tb_REQ_AUTO_REFRESH.check_refresh_with_active_bank
