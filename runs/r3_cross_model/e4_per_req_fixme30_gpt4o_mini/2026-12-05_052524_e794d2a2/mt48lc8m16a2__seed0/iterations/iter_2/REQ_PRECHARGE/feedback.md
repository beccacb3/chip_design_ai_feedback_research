### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### compile feedback
Compilation failed:
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:146: error: Missing argument 3 of call to task.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:146: error: Missing argument 4 of call to task.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:106: error: Missing argument 3 of call to task.
/work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:106: error: Missing argument 4 of call to task.
4 error(s) during elaboration.
