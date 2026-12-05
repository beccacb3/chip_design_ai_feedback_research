### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### compile feedback
Compilation failed:
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_PRECHARGE.sv:39: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_PRECHARGE.sv:71: syntax error
/work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_PRECHARGE.sv:81: syntax error
