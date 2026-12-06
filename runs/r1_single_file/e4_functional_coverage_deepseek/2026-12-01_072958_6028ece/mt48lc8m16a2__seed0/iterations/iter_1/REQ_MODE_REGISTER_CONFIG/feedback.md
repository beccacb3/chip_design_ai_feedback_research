### Requirement Group `[REQ_MODE_REGISTER_CONFIG]`
Requirement: The mode register is loaded with the address bus value when a load mode register command
is issued and all banks are precharged. The loaded mode register determines burst length
(1, 2, 4, or 8), CAS latency (2 or 3), burst type (sequential or interleaved), and write
burst mode. This requirement verifies that the mode register is updated and that the
derived burst length, CAS latency, and write burst mode signals reflect the loaded value.

- Group simulation status: PASS
- Requirement RTL code coverage: 100% (covered lines: [52, 53, 54, 55, 56, 57, 58, 170], uncovered lines: [])
- Requirement functional coverage: 82% (hit scenarios: ['load_mode_register_all_banks_precharged', 'burst_length_1_configured', 'burst_length_2_configured', 'burst_length_4_configured', 'burst_length_8_configured', 'cas_latency_2_configured', 'cas_latency_3_configured', 'sequential_burst_configured', 'write_burst_mode_programmed_length'], missed scenarios: ['write_burst_mode_single_location', 'interleaved_burst_configured'])

Update the testbench to thoroughly test and verify `[REQ_MODE_REGISTER_CONFIG]` while keeping all other passing requirement groups intact.
