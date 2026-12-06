### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       165 ns ERROR: tRP violation during Auto Refresh
at time       165 ns ERROR: All banks must be Precharge before Auto Refresh
at time       175 ns ERROR: tRC violation during Auto Refresh
at time       175 ns ERROR: All banks must be Precharge before Auto Refresh
at time       185 ns ERROR: all banks must be Precharge before Load Mode Register
at time       185 ns ERROR: tRC violation during Load Mode Register
INFO: Starting REQ_PRECHARGE tests
Test 1: precharge_all_banks
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_PRECHARGE.sv:217: FAIL: [REQ_PRECHARGE] precharge_all_banks: Not all banks precharged after all-bank precharge
       Time: 235000 Scope: tb_REQ_PRECHARGE
