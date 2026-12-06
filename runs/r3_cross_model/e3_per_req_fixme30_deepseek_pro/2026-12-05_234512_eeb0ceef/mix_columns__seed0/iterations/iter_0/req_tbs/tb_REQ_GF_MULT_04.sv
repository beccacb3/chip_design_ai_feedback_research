module tb_REQ_GF_MULT_04;

    // DUT instance
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Reference model for aes_mult_04
    function automatic [7:0] ref_aes_mult_04(input [7:0] b);
        reg [7:0] result;
        reg [7:0] temp;
        begin
            // Multiply by 2 in GF(2^8)
            temp = {b[6:0], 1'b0};
            if (b[7])
                temp = temp ^ 8'h1b;
            // Multiply by 2 again to get multiply by 4
            result = {temp[6:0], 1'b0};
            if (temp[7])
                result = result ^ 8'h1b;
            ref_aes_mult_04 = result;
        end
    endfunction

    // Task to test a specific input byte and check both outputs
    task automatic test_input_byte(input [7:0] byte_val);
        reg [7:0] expected_mult04;
        reg [7:0] col0, col1, col2, col3;
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] enc0, enc1, enc2, enc3;
        reg [7:0] y0, y1, y2;
        reg [7:0] dec0, dec1, dec2, dec3;
        reg [31:0] expected_enc;
        reg [31:0] expected_dec;
        begin
            // Compute expected aes_mult_04 result
            expected_mult04 = ref_aes_mult_04(byte_val);

            // Set up input: place byte_val in col[0] and col[1] to exercise
            // y0 and y1 paths. Use known values for other columns.
            // y0 = aes_mult_04(col[0] ^ col[1])
            // y1 = aes_mult_04(col[2] ^ col[3])
            // y2 = aes_mult_02(y0 ^ y1)
            // mix_out_dec = mix_out_enc ^ {y2, y0, y1, y2} (byte positions depend on DUT implementation)

            // We'll set col[0] = byte_val, col[1] = 0, col[2] = byte_val, col[3] = 0
            // Then y0 = aes_mult_04(byte_val ^ 0) = aes_mult_04(byte_val)
            // y1 = aes_mult_04(byte_val ^ 0) = aes_mult_04(byte_val)
            // y2 = aes_mult_02(y0 ^ y1) = aes_mult_02(expected_mult04 ^ expected_mult04) = aes_mult_02(0) = 0

            col0 = byte_val;
            col1 = 8'h00;
            col2 = byte_val;
            col3 = 8'h00;

            mix_in = {col0, col1, col2, col3};

            // Compute expected encryption output
            // sum_p[j] = XOR of all columns except col[j]
            sum_p0 = col1 ^ col2 ^ col3;
            sum_p1 = col0 ^ col2 ^ col3;
            sum_p2 = col0 ^ col1 ^ col3;
            sum_p3 = col0 ^ col1 ^ col2;

            // enc[j] = aes_mult_02(col[j]) ^ sum_p[j]
            enc0 = ref_aes_mult_02(col0) ^ sum_p0;
            enc1 = ref_aes_mult_02(col1) ^ sum_p1;
            enc2 = ref_aes_mult_02(col2) ^ sum_p2;
            enc3 = ref_aes_mult_02(col3) ^ sum_p3;

            expected_enc = {enc0, enc1, enc2, enc3};

            // Compute expected decryption output
            y0 = expected_mult04;  // aes_mult_04(col0 ^ col1)
            y1 = expected_mult04;  // aes_mult_04(col2 ^ col3)
            y2 = ref_aes_mult_02(y0 ^ y1);

            // From DUT specification: mix_out_dec is derived from mix_out_enc
            // by applying additional transformation using y[0:2].
            // Based on typical AES inverse MixColumns:
            // dec[0] = enc[0] ^ y2
            // dec[1] = enc[1] ^ y0
            // dec[2] = enc[2] ^ y1
            // dec[3] = enc[3] ^ y2
            // (This matches the internal signal description: mix_out_dec derived from mix_out_enc using y[0:2])
            dec0 = enc0 ^ y2;
            dec1 = enc1 ^ y0;
            dec2 = enc2 ^ y1;
            dec3 = enc3 ^ y2;

            expected_dec = {dec0, dec1, dec2, dec3};

            // Allow combinational logic to settle
            #1;

            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption output mismatch for input byte 0x%02h. Expected: 0x%08h, Got: 0x%08h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption output mismatch for input byte 0x%02h. Expected: 0x%08h, Got: 0x%08h",
                       byte_val, expected_dec, mix_out_dec);
            end

            // Verify that the aes_mult_04 result embedded in y0 and y1 is correct
            // by checking that dec[1] = enc[1] ^ y0, so y0 = enc[1] ^ dec[1]
            // and dec[2] = enc[2] ^ y1, so y1 = enc[2] ^ dec[2]
            // We can extract y0 and y1 from the outputs and compare with expected_mult04
            if (((mix_out_enc[23:16] ^ mix_out_dec[23:16]) !== expected_mult04) ||
                ((mix_out_enc[15:8] ^ mix_out_dec[15:8]) !== expected_mult04)) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04 result mismatch for input byte 0x%02h. Expected: 0x%02h",
                       byte_val, expected_mult04);
            end
        end
    endtask

    // Reference model for aes_mult_02
    function automatic [7:0] ref_aes_mult_02(input [7:0] b);
        reg [7:0] result;
        begin
            result = {b[6:0], 1'b0};
            if (b[7])
                result = result ^ 8'h1b;
            ref_aes_mult_02 = result;
        end
    endfunction

    // Test scenarios covering y0_upper_bits and y1_upper_bits
    // y0 = aes_mult_04(col[0] ^ col[1])
    // y1 = aes_mult_04(col[2] ^ col[3])
    // The "upper bits" refer to bits 7 and 6 of the input to aes_mult_04,
    // which determine the conditional XORs with 0x1b and 0x36.
    // We need to cover all 4 combinations of bits [7:6] for both y0 and y1 paths.

    // Scenarios:
    // y0_upper_bits_00: col[0]^col[1] has bits [7:6] = 00
    // y0_upper_bits_01: col[0]^col[1] has bits [7:6] = 01
    // y0_upper_bits_10: col[0]^col[1] has bits [7:6] = 10
    // y0_upper_bits_11: col[0]^col[1] has bits [7:6] = 11
    // Similarly for y1 with col[2]^col[3]

    // We'll test each scenario by setting appropriate column values
    // and verifying both encryption and decryption outputs.

    initial begin
        // Test y0_upper_bits_00: col[0]^col[1] = 0x00 (bits 7:6 = 00)
        // Set col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0x00
        test_input_byte(8'h00);

        // Test y0_upper_bits_01: col[0]^col[1] = 0x40 (bits 7:6 = 01)
        // Set col[0]=0x40, col[1]=0x00
        test_input_byte(8'h40);

        // Test y0_upper_bits_10: col[0]^col[1] = 0x80 (bits 7:6 = 10)
        // Set col[0]=0x80, col[1]=0x00
        test_input_byte(8'h80);

        // Test y0_upper_bits_11: col[0]^col[1] = 0xC0 (bits 7:6 = 11)
        // Set col[0]=0xC0, col[1]=0x00
        test_input_byte(8'hC0);

        // Additional corner cases for thorough coverage
        // Test with all bits set
        test_input_byte(8'hFF);

        // Test with alternating bits
        test_input_byte(8'h55);
        test_input_byte(8'hAA);

        // Test with specific values that exercise conditional XOR paths
        test_input_byte(8'h01);
        test_input_byte(8'h02);
        test_input_byte(8'h04);
        test_input_byte(8'h08);
        test_input_byte(8'h10);
        test_input_byte(8'h20);

        // All tests passed
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
