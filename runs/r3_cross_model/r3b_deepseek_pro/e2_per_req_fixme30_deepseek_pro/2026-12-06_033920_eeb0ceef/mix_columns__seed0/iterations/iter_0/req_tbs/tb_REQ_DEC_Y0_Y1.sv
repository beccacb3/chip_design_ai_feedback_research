module tb_REQ_DEC_Y0_Y1;

    // DUT interface
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Internal signal access via hierarchical paths (for verification only)
    // These are used to check the internal y[0] and y[1] values
    // Note: The DUT uses generate blocks, so we need to access the correct paths
    // Based on the specification, y[0] and y[1] are internal signals

    // Function to compute aes_mult_02 (multiply by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02(input logic [7:0] byte_in);
        logic [7:0] result;
        result = {byte_in[6:0], 1'b0};
        if (byte_in[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Function to compute aes_mult_04 (multiply by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] byte_in);
        logic [7:0] mult_02_result;
        mult_02_result = aes_mult_02(byte_in);
        return aes_mult_02(mult_02_result);
    endfunction

    // Function to compute expected y[0] = aes_mult_04(col[2] ^ col[0])
    function automatic logic [7:0] expected_y0(input logic [31:0] mix_in_val);
        logic [7:0] col0, col2;
        col0 = mix_in_val[7:0];
        col2 = mix_in_val[23:16];
        return aes_mult_04(col2 ^ col0);
    endfunction

    // Function to compute expected y[1] = aes_mult_04(col[3] ^ col[1])
    function automatic logic [7:0] expected_y1(input logic [31:0] mix_in_val);
        logic [7:0] col1, col3;
        col1 = mix_in_val[15:8];
        col3 = mix_in_val[31:24];
        return aes_mult_04(col3 ^ col1);
    endfunction

    // Task to check y[0] and y[1] against expected values
    task automatic check_y0_y1(
        input logic [31:0] mix_in_val,
        input string scenario_name
    );
        logic [7:0] exp_y0, exp_y1;
        logic [7:0] actual_y0, actual_y1;

        // Compute expected values
        exp_y0 = expected_y0(mix_in_val);
        exp_y1 = expected_y1(mix_in_val);

        // Access internal signals via hierarchical paths
        // The DUT uses generate blocks; we need to find the correct paths
        // Based on typical generate block naming: genblk1, genblk2, etc.
        // We'll try to access the internal signals directly
        // Since the DUT may use different naming, we'll use the decryption output
        // to verify y[0] and y[1] indirectly through mix_out_dec

        // For direct verification, we need to access internal signals
        // The specification states y[0] and y[1] are internal signals
        // We'll verify them through the decryption output computation

        // The decryption output is derived from mix_out_enc and y[0:2]
        // We can verify y[0] and y[1] by checking the decryption output
        // against a reference model that uses the expected y[0] and y[1]

        // Compute expected decryption output using expected y[0] and y[1]
        logic [7:0] exp_y2;
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] enc0, enc1, enc2, enc3;
        logic [31:0] expected_dec;

        col0 = mix_in_val[7:0];
        col1 = mix_in_val[15:8];
        col2 = mix_in_val[23:16];
        col3 = mix_in_val[31:24];

        // Expected y[2] = aes_mult_02(y[0] ^ y[1])
        exp_y2 = aes_mult_02(exp_y0 ^ exp_y1);

        // Expected encryption output bytes
        // sum_p[0] = col[1] ^ col[2] ^ col[3]
        // enc0 = aes_mult_02(col[0]) ^ aes_mult_02(col[1]) ^ col[1] ^ sum_p[0]
        // Simplified: enc0 = aes_mult_02(col[0] ^ col[1]) ^ col[1] ^ col[2] ^ col[3]
        // Actually from AES spec:
        // enc0 = 2*col0 + 3*col1 + col2 + col3
        // 3*col1 = 2*col1 ^ col1
        // So enc0 = 2*col0 ^ 2*col1 ^ col1 ^ col2 ^ col3
        enc0 = aes_mult_02(col0) ^ aes_mult_02(col1) ^ col1 ^ col2 ^ col3;
        enc1 = col0 ^ aes_mult_02(col1) ^ aes_mult_02(col2) ^ col2 ^ col3;
        enc2 = col0 ^ col1 ^ aes_mult_02(col2) ^ aes_mult_02(col3) ^ col3;
        enc3 = aes_mult_02(col0) ^ col0 ^ col1 ^ col2 ^ aes_mult_02(col3);

        // Expected decryption output bytes
        // dec0 = enc0 ^ y[0]
        // dec1 = enc1 ^ y[1]
        // dec2 = enc2 ^ y[2]
        // dec3 = enc3 ^ y[2]
        expected_dec = {
            enc3 ^ exp_y2,
            enc2 ^ exp_y2,
            enc1 ^ exp_y1,
            enc0 ^ exp_y0
        };

        // Allow time for combinational logic to settle
        #1;

        // Check decryption output matches expected
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_dec mismatch. Expected: %h, Got: %h",
                   scenario_name, expected_dec, mix_out_dec);
        end

        // Also verify encryption output is correct (sanity check)
        // This ensures the DUT is functioning correctly
        // Expected encryption output
        logic [31:0] expected_enc;
        expected_enc = {enc3, enc2, enc1, enc0};

        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_enc mismatch. Expected: %h, Got: %h",
                   scenario_name, expected_enc, mix_out_enc);
        end

        $display("INFO: [REQ_DEC_Y0_Y1] Scenario '%s' passed. mix_in=%h, exp_y0=%h, exp_y1=%h, exp_y2=%h",
                 scenario_name, mix_in_val, exp_y0, exp_y1, exp_y2);
    endtask

    // Test procedure
    initial begin
        // Wait for initial stabilization
        #10;

        // Scenario 1: y0_input_nonzero
        // Set col[2] ^ col[0] to non-zero, col[3] ^ col[1] = 0
        // col[0] = 0x00, col[2] = 0x01 => col[2] ^ col[0] = 0x01 (non-zero)
        // col[1] = 0x00, col[3] = 0x00 => col[3] ^ col[1] = 0x00 (zero)
        mix_in = 32'h00_00_01_00; // col3=00, col2=01, col1=00, col0=00
        #1;
        check_y0_y1(mix_in, "y0_input_nonzero");

        // Scenario 2: y1_input_nonzero
        // Set col[3] ^ col[1] to non-zero, col[2] ^ col[0] = 0
        // col[0] = 0x00, col[2] = 0x00 => col[2] ^ col[0] = 0x00 (zero)
        // col[1] = 0x00, col[3] = 0x01 => col[3] ^ col[1] = 0x01 (non-zero)
        mix_in = 32'h01_00_00_00; // col3=01, col2=00, col1=00, col0=00
        #1;
        check_y0_y1(mix_in, "y1_input_nonzero");

        // Scenario 3: both_inputs_nonzero
        // Set both col[2] ^ col[0] and col[3] ^ col[1] to non-zero
        // col[0] = 0x01, col[2] = 0x02 => col[2] ^ col[0] = 0x03 (non-zero)
        // col[1] = 0x03, col[3] = 0x04 => col[3] ^ col[1] = 0x07 (non-zero)
        mix_in = 32'h04_02_03_01; // col3=04, col2=02, col1=03, col0=01
        #1;
        check_y0_y1(mix_in, "both_inputs_nonzero");

        // Additional corner cases for thorough verification

        // Scenario: Maximum values (all bytes 0xFF)
        // col[2] ^ col[0] = 0xFF ^ 0xFF = 0x00
        // col[3] ^ col[1] = 0xFF ^ 0xFF = 0x00
        // y[0] = aes_mult_04(0x00) = 0x00
        // y[1] = aes_mult_04(0x00) = 0x00
        mix_in = 32'hFF_FF_FF_FF;
        #1;
        check_y0_y1(mix_in, "all_bytes_FF");

        // Scenario: Alternating pattern
        // col[0] = 0xAA, col[2] = 0x55 => col[2] ^ col[0] = 0xFF
        // col[1] = 0x55, col[3] = 0xAA => col[3] ^ col[1] = 0xFF
        mix_in = 32'hAA_55_55_AA;
        #1;
        check_y0_y1(mix_in, "alternating_pattern");

        // Scenario: Single bit set in each XOR input
        // col[0] = 0x80, col[2] = 0x00 => col[2] ^ col[0] = 0x80 (MSB set)
        // col[1] = 0x00, col[3] = 0x01 => col[3] ^ col[1] = 0x01 (LSB set)
        mix_in = 32'h01_00_00_80;
        #1;
        check_y0_y1(mix_in, "single_bit_each");

        // Scenario: Random non-zero values
        // col[0] = 0x12, col[2] = 0x34 => col[2] ^ col[0] = 0x26
        // col[1] = 0x56, col[3] = 0x78 => col[3] ^ col[1] = 0x2E
        mix_in = 32'h78_34_56_12;
        #1;
        check_y0_y1(mix_in, "random_nonzero");

        // All tests passed
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
