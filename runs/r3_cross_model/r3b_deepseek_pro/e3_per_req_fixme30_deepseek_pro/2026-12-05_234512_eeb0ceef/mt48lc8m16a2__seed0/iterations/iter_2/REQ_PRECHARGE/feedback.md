### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       285 ns ERROR: tRP violation during Auto Refresh
at time       285 ns ERROR: All banks must be Precharge before Auto Refresh
at time       295 ns ERROR: tRC violation during Auto Refresh
at time       295 ns ERROR: All banks must be Precharge before Auto Refresh
at time       305 ns ERROR: tRC violation during Auto Refresh
at time       305 ns ERROR: All banks must be Precharge before Auto Refresh
at time       315 ns ERROR: tRC violation during Auto Refresh
at time       315 ns ERROR: All banks must be Precharge before Auto Refresh
at time       325 ns ERROR: tRC violation during Auto Refresh
at time       325 ns ERROR: All banks must be Precharge before Auto Refresh
at time       335 ns ERROR: tRC violation during Auto Refresh
at time       335 ns ERROR: All banks must be Precharge before Auto Refresh
at time       345 ns ERROR: tRC violation during Auto Refresh
at time       345 ns ERROR: All banks must be Precharge before Auto Refresh
at time       355 ns ERROR: tRC violation during Auto Refresh
at time       355 ns ERROR: All banks must be Precharge before Auto Refresh
at time       365 ns ERROR: tRC violation during Auto Refresh
at time       365 ns ERROR: All banks must be Precharge before Auto Refresh
at time       375 ns ERROR: tRC violation during Auto Refresh
at time       375 ns ERROR: All banks must be Precharge before Auto Refresh
at time       385 ns ERROR: tRC violation during Auto Refresh
at time       385 ns ERROR: All banks must be Precharge before Auto Refresh
at time       395 ns ERROR: tRC violation during Auto Refresh
at time       395 ns ERROR: All banks must be Precharge before Auto Refresh
at time       405 ns ERROR: tRC violation during Auto Refresh
at time       405 ns ERROR: All banks must be Precharge before Auto Refresh
at time       415 ns ERROR: tRC violation during Auto Refresh
at time       415 ns ERROR: All banks must be Precharge before Auto Refresh
at time       425 ns ERROR: tRC violation during Auto Refresh
at time       425 ns ERROR: All banks must be Precharge before Auto Refresh
at time       435 ns ERROR: tRC violation during Auto Refresh
at time       435 ns ERROR: All banks must be Precharge before Auto Refresh
at time       445 ns ERROR: all banks must be Precharge before Load Mode Register
at time       445 ns ERROR: tRC violation during Load Mode Register
at time       455 ns ERROR: all banks must be Precharge before Load Mode Register
at time       455 ns ERROR: tRC violation during Load Mode Register
at time       455 ns ERROR: tMRD violation during Load Mode Register
at time       465 ns ERROR: all banks must be Precharge before Load Mode Register
at time       465 ns ERROR: tRC violation during Load Mode Register
at time       465 ns ERROR: tMRD violation during Load Mode Register
INFO: Starting REQ_PRECHARGE tests
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:211: FAIL: [REQ_PRECHARGE] Initialization: Not all banks precharged after init
       Time: 485000 Scope: tb_REQ_PRECHARGE
