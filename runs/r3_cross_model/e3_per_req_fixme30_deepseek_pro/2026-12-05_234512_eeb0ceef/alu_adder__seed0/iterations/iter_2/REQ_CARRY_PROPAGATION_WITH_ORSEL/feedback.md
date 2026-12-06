### Requirement Group `[REQ_CARRY_PROPAGATION_WITH_ORSEL]`
Requirement: Each carry bit is computed from the operand AND, operand OR, incoming carry, and ORsel. When ORsel is zero, the standard carry recurrence is used. When ORsel is one, the next carry equals the bitwise OR of the corresponding operand bits.

### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
Starting REQ_CARRY_PROPAGATION_WITH_ORSEL tests...
FATAL: /work/runs/r3_cross_model/e3_per_req_fixme30_deepseek_pro/2026-12-05_234512_eeb0ceef/alu_adder__seed0/iterations/iter_1/req_tbs/tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.sv:128: FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate_cin1: carry_out mismatch. Got 111111110, expected 111111111
       Time: 12000 Scope: tb_REQ_CARRY_PROPAGATION_WITH_ORSEL.check_scenario
