### Requirement Group `[REQ_GRANT_MASTER2]`
Requirement: When in GNT_2 state, the arbiter asserts gnt2, selects master 2's inputs via muxSel, and holds the grant while req2 remains asserted. When req2 deasserts, the arbiter deasserts gnt2 and transitions to REQ_0.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [112, 113, 115, 116], uncovered lines: [])
- Requirement functional coverage: 80% (hit scenarios: ['master2_granted_with_request', 'master2_granted_request_released', 'grant_acquisition', 'grant_release'], missed scenarios: ['grant_retention_under_contention'])

Update the testbench to thoroughly test and verify `[REQ_GRANT_MASTER2]` while keeping all other passing requirement groups intact.
