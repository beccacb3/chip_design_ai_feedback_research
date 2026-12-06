### Requirement Group `[REQ_CARRY_PROPAGATION_WITH_ORSEL]`
Requirement: Each carry bit is computed from the operand AND, operand OR, incoming carry, and ORsel. When ORsel is zero, the standard carry recurrence is used. When ORsel is one, the next carry equals the bitwise OR of the corresponding operand bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CARRY_PROPAGATION_WITH_ORSEL tests...
FATAL: /work/runs/r3_cross_model/e2_per_req_fixme30_deepseek_pro/2026-12-06_033920_eeb0ceef/alu_adder__seed0/iterations/iter_0/req_tbs/tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.sv:122: FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate_with_carry_in: carry_out mismatch. Expected 1ff, got 1fe
       Time: 12000 Scope: tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.check_carry_propagation
