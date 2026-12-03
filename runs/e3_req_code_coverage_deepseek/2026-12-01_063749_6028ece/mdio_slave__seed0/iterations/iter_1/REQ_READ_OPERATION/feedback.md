### Requirement Group `[REQ_READ_OPERATION]`
Requirement: When a read operation is decoded (opcode 10), the module must drive the MDIO line with the data from the reg_din 
input. The data is shifted out serially, MSB first. The reg_read output signal must be asserted during the data 
output phase. The MDIO line is driven by the module when cd_oe is low, and the mux_0 signal selects the data bit 
to be transmitted.

- Group simulation status: PASS
- Requirement RTL code coverage: 60% (covered lines: [92, 116, 230, 238, 247, 349, 353, 354, 355], uncovered lines: [84, 88, 226, 234, 243, 345])

Update the testbench to thoroughly test and verify `[REQ_READ_OPERATION]` while keeping all other passing requirement groups intact.
