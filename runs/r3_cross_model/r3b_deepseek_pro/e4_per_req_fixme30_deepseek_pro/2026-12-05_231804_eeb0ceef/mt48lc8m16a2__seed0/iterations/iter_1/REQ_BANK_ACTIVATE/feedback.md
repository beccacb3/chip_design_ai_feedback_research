### Requirement Group `[REQ_BANK_ACTIVATE]`
Requirement: An activate command selects a bank via the bank address and latches the row address for
that bank. The bank transitions from precharged to active state, and timing checkpoints
for RAS and RCD are recorded. Activation is only valid when the target bank is precharged.
This requirement verifies that the correct bank state and row address are updated for
each of the four banks.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time        35 ns ERROR: all banks must be Precharge before Load Mode Register
at time        35 ns ERROR: tRC violation during Load Mode Register
Starting REQ_BANK_ACTIVATE tests...
Test: activate_bank0_precharged
at time       215 ns ERROR: tWR violation during Precharge all bank
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_deepseek_pro/2026-12-05_231804_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BANK_ACTIVATE.sv:221: FAIL: [REQ_BANK_ACTIVATE] Bank 0 row activation failed. Expected aaaa, got zzzz
       Time: 365000 Scope: tb_REQ_BANK_ACTIVATE.verify_bank_active
