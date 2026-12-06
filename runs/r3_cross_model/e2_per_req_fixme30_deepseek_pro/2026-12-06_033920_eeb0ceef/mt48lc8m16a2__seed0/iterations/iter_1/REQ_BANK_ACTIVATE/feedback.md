### Requirement Group `[REQ_BANK_ACTIVATE]`
Requirement: An activate command selects a bank via the bank address and latches the row address for
that bank. The bank transitions from precharged to active state, and timing checkpoints
for RAS and RCD are recorded. Activation is only valid when the target bank is precharged.
This requirement verifies that the correct bank state and row address are updated for
each of the four banks.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
at time       270 ns ERROR: all banks must be Precharge before Load Mode Register
Starting REQ_BANK_ACTIVATE tests...
Test: activate_bank0_precharged
at time       280 ns ERROR: all banks must be Precharge before Load Mode Register
at time       280 ns ERROR: tMRD violation during Load Mode Register
at time       310 ns ERROR: tRP violation during Activate bank 0
at time       320 ns ERROR: tRCD violation during Read or Write to Bank 0
at time       350 ns ERROR: tRAS violation during Precharge bank 0
at time       350 ns ERROR: tWR violation during Precharge bank 0
at time       370 ns ERROR: tRP violation during Activate bank 0
at time       380 ns ERROR: tRCD violation during Read or Write to Bank 0
at time       440 ns ERROR: tRP violation during Activate bank 0
at time       450 ns ERROR: tRCD violation during Read or Write to Bank 0
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/mt48lc8m16a2__seed0/iterations/iter_0/req_tbs/tb_REQ_BANK_ACTIVATE.sv:270: FAIL: [REQ_BANK_ACTIVATE] Bank 0 activation did not restore original row data (expected aaaa, got zzzz)
       Time: 480000 Scope: tb_REQ_BANK_ACTIVATE.test_activate_precharged
