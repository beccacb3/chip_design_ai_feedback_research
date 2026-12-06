### Requirement Group `[REQ_CARRY_PROPAGATION_WITH_ORSEL]`
Requirement: Each carry bit is computed from the operand AND, operand OR, incoming carry, and ORsel. When ORsel is zero, the standard carry recurrence is used. When ORsel is one, the next carry equals the bitwise OR of the corresponding operand bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/e2_per_req_fixme30_deepseek/2026-12-04_163906_8598708/alu_adder__seed0/iterations/iter_1/req_tbs/tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.sv:93: FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] random_pattern2: carry_out mismatch. Expected 1ff, got 000
       Time: 13000 Scope: tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.check_carry
