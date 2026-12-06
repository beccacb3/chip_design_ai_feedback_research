### Requirement Group `[REQ_REGISTER_INCREMENT]`
Requirement: When reg_incr is asserted and a source register is selected via inst_src (or inst_src_in when reg_sr_clr is active), the selected register is incremented by 1 for byte operations or by 2 for word operations. The stack pointer r1 masks bit 0 to zero after increment.
- Group simulation status: PASS
- Requirement RTL code coverage: 93% (covered lines: [95, 102, 109, 116, 123, 130, 137, 144, 151, 158, 165, 172, 179], uncovered lines: [68])
- Requirement functional coverage: 84% (hit scenarios: ['word_increment_r3', 'byte_increment_r3', 'word_increment_r4', 'byte_increment_r4', 'word_increment_r5', 'byte_increment_r5', 'word_increment_r6', 'byte_increment_r6', 'word_increment_r7', 'byte_increment_r7', 'word_increment_r8', 'byte_increment_r8', 'word_increment_r9', 'byte_increment_r9', 'word_increment_r10', 'byte_increment_r10', 'word_increment_r11', 'byte_increment_r11', 'word_increment_r12', 'byte_increment_r12', 'word_increment_r13', 'byte_increment_r13', 'word_increment_r14', 'byte_increment_r14', 'word_increment_r15', 'byte_increment_r15'], missed scenarios: ['word_increment_r1', 'byte_increment_r1', 'word_increment_wraparound', 'byte_increment_wraparound', 'increment_with_sr_clr'])

Update the testbench to thoroughly test and verify `[REQ_REGISTER_INCREMENT]` while keeping all other passing requirement groups intact.
