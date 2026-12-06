### Requirement Group `[REQ_CARRY_IN_INIT]`
Requirement: Initializes the carry chain by assigning the carry_in input to the
least significant bit of the carry_out register. This establishes the
starting carry value for the addition operation.


### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CARRY_IN_INIT tests
  carry_in_zero: carry_in=0 initialized correctly
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_CARRY_IN_INIT.sv:55: FAIL: [REQ_CARRY_IN_INIT] carry_in_one: z[0] = 0, expected 1
       Time: 3000 Scope: tb_REQ_CARRY_IN_INIT.check_carry_init
