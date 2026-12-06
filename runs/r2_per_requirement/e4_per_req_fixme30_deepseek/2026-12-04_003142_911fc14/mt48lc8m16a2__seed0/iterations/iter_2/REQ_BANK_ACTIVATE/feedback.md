### Requirement Group `[REQ_BANK_ACTIVATE]`
Requirement: An activate command selects a bank via the bank address and latches the row address for
that bank. The bank transitions from precharged to active state, and timing checkpoints
for RAS and RCD are recorded. Activation is only valid when the target bank is precharged.
This requirement verifies that the correct bank state and row address are updated for
each of the four banks.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Test 1: Activate bank 0 from precharged
at time       175 ns ERROR: Bank 0 is not Precharged.
FATAL: /work/runs/e4_per_req_fixme30_deepseek/2026-12-04_003142_911fc14/mt48lc8m16a2__seed0/iterations/iter_1/req_tbs/tb_REQ_BANK_ACTIVATE.sv:121: FAIL: [REQ_BANK_ACTIVATE] Bank 0 activation failed - data bus not driven after read
       Time: 227000 Scope: tb_REQ_BANK_ACTIVATE.verify_activate
