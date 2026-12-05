### Requirement Group `[REQ_ID_STALL_OR_FLUSH]`
Requirement: When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted),
the pipeline registers for ALUOp, memory access, register write, trap, error,
and register-usage signals must be cleared to zero, while other signals still
capture the ID stage inputs. This handles pipeline hazards and control flow changes.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [87, 91, 92, 98, 103, 105, 106, 112, 113, 114, 115], uncovered lines: [])
- Requirement functional coverage: 0% (hit scenarios: [], missed scenarios: ['id_stall_active', 'id_flush_active', 'id_stall_with_aluop', 'id_flush_with_memread', 'stall_with_register_write', 'flush_with_memory_write'])

Update the testbench to thoroughly test and verify `[REQ_ID_STALL_OR_FLUSH]` while keeping all other passing requirement groups intact.
