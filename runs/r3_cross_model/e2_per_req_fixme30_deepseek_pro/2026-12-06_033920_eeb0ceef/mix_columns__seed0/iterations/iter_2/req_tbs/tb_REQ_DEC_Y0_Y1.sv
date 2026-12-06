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

    // Function to compute aes_mult_08 (multiply by 8 in GF(2^8))
    function automatic logic [7:0] aes_mult_08(input logic [7:0] byte_in);
        logic [7:0] mult_04_result;
        mult_04_result = aes_mult_04(byte_in);
        return aes_mult_02(mult_04_result);
    endfunction

    // Function to compute aes_mult_09 (multiply by 9 in GF(2^8))
    function automatic logic [7:0] aes_mult_09(input logic [7:0] byte_in);
        return aes_mult_08(byte_in) ^ byte_in;
    endfunction

    // Function to compute aes_mult_0b (multiply by 0x0b in GF(2^8))
    function automatic logic [7:0] aes_mult_0b(input logic [7:0] byte_in);
        return aes_mult_08(byte_in) ^ aes_mult_02(byte_in) ^ byte_in;
    endfunction

    // Function to compute aes_mult_0d (multiply by 0x0d in GF(2^8))
    function automatic logic [7:0] aes_mult_0d(input logic [7:0] byte_in);
        return aes_mult_08(byte_in) ^ aes_mult_04(byte_in) ^ byte_in;
    endfunction

    // Function to compute aes_mult_0e (multiply by 0x0e in GF(2^8))
    function automatic logic [7:0] aes_mult_0e(input logic [7:0] byte_in);
        return aes_mult_08(byte_in) ^ aes_mult_04(byte_in) ^ aes_mult_02(byte_in);
    endfunction

    // Function to compute expected y[0] = aes_mult_04(col[2] ^ col[0])
    function automatic logic [7:0] expected_y0(input logic [31:0] mix_in_val);
        logic [7:0] col0;
        logic [7:0] col2;
        col0 = mix_in_val[7:0];
        col2 = mix_in_val[23:16];
        return aes_mult_04(col2 ^ col0);
    endfunction

    // Function to compute expected y[1] = aes_mult_04(col[3] ^ col[1])
    function automatic logic [7:0] expected_y1(input logic [31:0] mix_in_val);
        logic [7:0] col1;
        logic [7:0] col3;
        col1 = mix_in_val[15:8];
        col3 = mix_in_val[31:24];
        return aes_mult_04(col3 ^ col1);
    endfunction

    // Function to compute expected encryption output per AES MixColumns
    function automatic logic [31:0] expected_encryption(input logic [31:0] mix_in_val);
        logic [7:0] col0;
        logic [7:0] col1;
        logic [7:0] col2;
        logic [7:0] col3;
        logic [7:0] enc0;
        logic [7:0] enc1;
        logic [7:0] enc2;
        logic [7:0] enc3;

        col0 = mix_in_val[7:0];
        col1 = mix_in_val[15:8];
        col2 = mix_in_val[23:16];
        col3 = mix_in_val[31:24];

        // AES MixColumns matrix multiplication for encryption:
        // [02 03 01 01]   [col0]
        // [01 02 03 01] * [col1]
        // [01 01 02 03]   [col2]
        // [03 01 01 02]   [col3]
        enc0 = aes_mult_02(col0) ^ aes_mult_02(col1) ^ col1 ^ col2 ^ col3;
        enc1 = col0 ^ aes_mult_02(col1) ^ aes_mult_02(col2) ^ col2 ^ col3;
        enc2 = col0 ^ col1 ^ aes_mult_02(col2) ^ aes_mult_02(col3) ^ col3;
        enc3 = aes_mult_02(col0) ^ col0 ^ col1 ^ col2 ^ aes_mult_02(col3);

        return {enc3, enc2, enc1, enc0};
    endfunction

    // Function to compute expected decryption output per AES inverse MixColumns
    function automatic logic [31:0] expected_decryption(input logic [31:0] mix_in_val);
        logic [7:0] col0;
        logic [7:0] col1;
        logic [7:0] col2;
        logic [7:0] col3;
        logic [7:0] dec0;
        logic [7:0] dec1;
        logic [7:0] dec2;
        logic [7:0] dec3;

        col0 = mix_in_val[7:0];
        col1 = mix_in_val[15:8];
        col2 = mix_in_val[23:16];
        col3 = mix_in_val[31:24];

        // AES inverse MixColumns matrix multiplication:
        // [0e 0b 0d 09]   [col0]
        // [09 0e 0b 0d] * [col1]
        // [0d 09 0e 0b]   [col2]
        // [0b 0d 09 0e]   [col3]
        dec0 = aes_mult_0e(col0) ^ aes_mult_0b(col1) ^ aes_mult_0d(col2) ^ aes_mult_09(col3);
        dec1 = aes_mult_09(col0) ^ aes_mult_0e(col1) ^ aes_mult_0b(col2) ^ aes_mult_0d(col3);
        dec2 = aes_mult_0d(col0) ^ aes_mult_09(col1) ^ aes_mult_0e(col2) ^ aes_mult_0b(col3);
        dec3 = aes_mult_0b(col0) ^ aes_mult_0d(col1) ^ aes_mult_09(col2) ^ aes_mult_0e(col3);

        return {dec3, dec2, dec1, dec0};
    endfunction

    // Task to verify y[0] and y[1] indirectly through the relationship
    // between encryption and decryption outputs.
    // The DUT computes y[0] and y[1] internally; we verify their correctness
    // by checking that the decryption output matches the inverse MixColumns
    // specification, which depends on correct y[0] and y[1] computation.
    task automatic check_y0_y1(
        input logic [31:0] mix_in_val,
        input string scenario_name
    );
        logic [31:0] exp_enc;
        logic [31:0] exp_dec;
        logic [7:0]  exp_y0;
        logic [7:0]  exp_y1;

        // Compute expected values
        exp_enc = expected_encryption(mix_in_val);
        exp_dec = expected_decryption(mix_in_val);
        exp_y0  = expected_y0(mix_in_val);
        exp_y1  = expected_y1(mix_in_val);

        // Allow time for combinational logic to settle
        #1;

        // Check encryption output
        if (mix_out_enc !== exp_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_enc mismatch. Expected: %h, Got: %h",
                   scenario_name, exp_enc, mix_out_enc);
        end

        // Check decryption output
        if (mix_out_dec !== exp_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_dec mismatch. Expected: %h, Got: %h",
                   scenario_name, exp_dec, mix_out_dec);
        end

        $display("INFO: [REQ_DEC_Y0_Y1] Scenario '%s' passed. mix_in=%h, exp_y0=%h, exp_y1=%h, enc=%h, dec=%h",
                 scenario_name, mix_in_val, exp_y0, exp_y1, exp_enc, exp_dec);
    endtask

    // Test procedure
    initial begin
        // Wait for initial stabilization
        #10;

        // Scenario 1: y0_input_nonzero
        // col[2] ^ col[0] non-zero, col[3] ^ col[1] = 0
        // col[0]=0x00, col[2]=0x01 => col[2]^col[0]=0x01 (non-zero)
        // col[1]=0x00, col[3]=0x00 => col[3]^col[1]=0x00 (zero)
        mix_in = 32'h00_00_01_00;
        #1;
        check_y0_y1(mix_in, "y0_input_nonzero");

        // Scenario 2: y1_input_nonzero
        // col[3] ^ col[1] non-zero, col[2] ^ col[0] = 0
        // col[0]=0x00, col[2]=0x00 => col[2]^col[0]=0x00 (zero)
        // col[1]=0x00, col[3]=0x01 => col[3]^col[1]=0x01 (non-zero)
        mix_in = 32'h01_00_00_00;
        #1;
        check_y0_y1(mix_in, "y1_input_nonzero");

        // Scenario 3: both_inputs_nonzero
        // Both col[2]^col[0] and col[3]^col[1] non-zero
        // col[0]=0x01, col[2]=0x02 => col[2]^col[0]=0x03 (non-zero)
        // col[1]=0x03, col[3]=0x04 => col[3]^col[1]=0x07 (non-zero)
        mix_in = 32'h04_02_03_01;
        #1;
        check_y0_y1(mix_in, "both_inputs_nonzero");

        // Additional corner cases

        // Scenario: All bytes 0xFF
        // col[2]^col[0] = 0xFF^0xFF = 0x00
        // col[3]^col[1] = 0xFF^0xFF = 0x00
        // y[0] = aes_mult_04(0x00) = 0x00
        // y[1] = aes_mult_04(0x00) = 0x00
        mix_in = 32'hFF_FF_FF_FF;
        #1;
        check_y0_y1(mix_in, "all_bytes_FF");

        // Scenario: Alternating pattern
        // col[0]=0xAA, col[2]=0x55 => col[2]^col[0]=0xFF
        // col[1]=0x55, col[3]=0xAA => col[3]^col[1]=0xFF
        mix_in = 32'hAA_55_55_AA;
        #1;
        check_y0_y1(mix_in, "alternating_pattern");

        // Scenario: Single bit set in each XOR input
        // col[0]=0x80, col[2]=0x00 => col[2]^col[0]=0x80 (MSB set)
        // col[1]=0x00, col[3]=0x01 => col[3]^col[1]=0x01 (LSB set)
        mix_in = 32'h01_00_00_80;
        #1;
        check_y0_y1(mix_in, "single_bit_each");

        // Scenario: Random non-zero values
        // col[0]=0x12, col[2]=0x34 => col[2]^col[0]=0x26
        // col[1]=0x56, col[3]=0x78 => col[3]^col[1]=0x2E
        mix_in = 32'h78_34_56_12;
        #1;
        check_y0_y1(mix_in, "random_nonzero");

        // All tests passed
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
