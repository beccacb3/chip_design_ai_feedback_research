### Requirement Group `[REQ_PRECHARGE]`
Requirement: A precharge command deactivates the selected bank or all banks. When A10 is high, all
banks are precharged; when A10 is low, only the bank selected by the bank address is
precharged. The bank state registers are updated to precharged, and timing checkpoints
for RP are recorded. This requirement verifies that precharge correctly updates bank
states for both single-bank and all-bank precharge operations.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        15 ns ERROR: Bank 0 is not Precharged.
at time        15 ns ERROR: tMRD violation during Activate bank = 0
at time        15 ns ERROR: tRC violation during Activate bank = 0
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_gpt4o_mini/2026-12-06_000917_14ed713b/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_PRECHARGE.sv:137: FAIL: [REQ_PRECHARGE] Bank 1 not precharged
       Time: 45000 Scope: tb_REQ_PRECHARGE.check_bank_states
