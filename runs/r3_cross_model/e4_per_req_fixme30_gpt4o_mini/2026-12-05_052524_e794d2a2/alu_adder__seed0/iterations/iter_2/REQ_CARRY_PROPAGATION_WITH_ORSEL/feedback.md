### Requirement Group `[REQ_CARRY_PROPAGATION_WITH_ORSEL]`
Requirement: Each carry bit is computed from the operand AND, operand OR, incoming carry, and ORsel. When ORsel is zero, the standard carry recurrence is used. When ORsel is one, the next carry equals the bitwise OR of the corresponding operand bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
FATAL: /work/runs/r3_cross_model/e4_per_req_fixme30_gpt4o_mini/2026-12-05_052524_e794d2a2/alu_adder__seed0/iterations/iter_1/req_tbs/tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.sv:51: FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate failed
       Time: 10000 Scope: tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.test_normal_carry_generate
