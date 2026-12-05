### Requirement Group `[REQ_RASTER_DONE]`
Requirement: In raster_state, when the major coordinate has reached its goal and the module is
busy, the module must deassert busy_o and clear valid_o, indicating the line
drawing is complete. The FSM then transitions back to wait_state.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [52, 210, 211], uncovered lines: [])
- Requirement functional coverage: 50% (hit scenarios: ['line_complete'], missed scenarios: ['line_complete_no_read'])

Update the testbench to thoroughly test and verify `[REQ_RASTER_DONE]` while keeping all other passing requirement groups intact.
