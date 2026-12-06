### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        25 ns ERROR: tRC violation during Auto Refresh
at time        25 ns ERROR: All banks must be Precharge before Auto Refresh
at time        45 ns ERROR: tRC violation during Auto Refresh
at time        45 ns ERROR: All banks must be Precharge before Auto Refresh
at time        65 ns ERROR: tRC violation during Auto Refresh
at time        65 ns ERROR: All banks must be Precharge before Auto Refresh
at time        85 ns ERROR: Bank 3 is not Precharged.
at time        85 ns ERROR: tRC violation during Activate bank = 3
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_gpt4o_mini/2026-12-05_205018_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:86: FAIL: [REQ_PRECHARGE] Precharge all banks failed
       Time: 100000 Scope: tb_REQ_PRECHARGE.precharge_all_banks
