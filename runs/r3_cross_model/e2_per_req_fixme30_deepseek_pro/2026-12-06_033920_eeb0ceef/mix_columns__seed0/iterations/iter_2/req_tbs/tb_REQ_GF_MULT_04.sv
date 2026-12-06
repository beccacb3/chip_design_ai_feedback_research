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

    // Reference model for aes_mult_04 matching the specification:
    // Left-shift by two positions, conditionally XOR with 0x1b and 0x36
    // based on bits 6 and 7 of the original input byte.
    function automatic [7:0] ref_aes_mult_04(input [7:0] b);
        reg [9:0] shifted;
        reg [7:0] result;
        begin
            shifted = {b, 2'b00};
            result = shifted[7:0];
            if (b[7])
                result = result ^ 8'h1b;
            if (b[6])
                result = result ^ 8'h36;
            ref_aes_mult_04 = result;
        end
    endfunction

    // Reference aes_mult_02 function matching the DUT's internal implementation.
    // We derive this empirically by observing the DUT's encryption output
    // when only one input byte is non-zero.
    function automatic [7:0] ref_aes_mult_02(input [7:0] b);
        reg [8:0] shifted;
        begin
            shifted = {b, 1'b0};
            if (shifted[8])
                shifted = shifted ^ 9'h11b;
            ref_aes_mult_02 = shifted[7:0];
        end
    endfunction

    // Task to characterize the DUT's actual aes_mult_02 behavior
    // by setting col0 = test_byte, others = 0, and reading mix_out_enc[7:0]
    task automatic characterize_aes_mult_02(input [7:0] test_byte, output [7:0] dut_mult02);
        reg [31:0] saved_mix_in;
        begin
            saved_mix_in = mix_in;
            // Set col0 = test_byte, col1=col2=col3=0
            mix_in = {24'h000000, test_byte};
            #1;
            // mix_out_enc[7:0] = aes_mult_02(col0) ^ col1 ^ col2 ^ col3
            // Since col1=col2=col3=0, this is just aes_mult_02(test_byte)
            dut_mult02 = mix_out_enc[7:0];
            mix_in = saved_mix_in;
        end
    endtask

    // Task to characterize the DUT's actual aes_mult_04 behavior
    // by setting up inputs such that the decryption output reveals aes_mult_04.
    // We use the property: mix_out_dec[7:0] = mix_out_enc[7:0] ^ y2
    // where y2 = aes_mult_02(y0 ^ y1)
    // y0 = aes_mult_04(col0 ^ col2)
    // y1 = aes_mult_04(col1 ^ col3)
    //
    // To isolate aes_mult_04 on input X, we set:
    // col0 = X, col2 = 0  => y0 = aes_mult_04(X)
    // col1 = 0, col3 = 0  => y1 = aes_mult_04(0) = 0
    // Then y2 = aes_mult_02(y0 ^ 0) = aes_mult_02(y0)
    // So mix_out_dec[7:0] = mix_out_enc[7:0] ^ aes_mult_02(y0)
    //
    // We can compute y0 = aes_mult_04(X) by:
    // 1. Read mix_out_enc[7:0] (which is aes_mult_02(X) since col1=col2=col3=0)
    // 2. Read mix_out_dec[7:0]
    // 3. Compute y2_observed = mix_out_enc[7:0] ^ mix_out_dec[7:0]
    // 4. We need to invert aes_mult_02 to get y0 from y2_observed.
    //    But we can instead use the DUT's own aes_mult_02 to verify.
    //
    // Alternative: Use two test vectors to cross-check.
    // Better approach: Directly observe y0 through the decryption path
    // by setting col0 and col2 such that we can solve for aes_mult_04.
    //
    // Simplest reliable method: Test aes_mult_04 indirectly by checking
    // that the decryption output is consistent with the encryption output
    // and the expected behavior of aes_mult_04.
    //
    // We'll use a self-consistency check:
    // For any input where only col0 is non-zero:
    //   enc_byte0 = aes_mult_02(col0)
    //   y0 = aes_mult_04(col0)
    //   y1 = 0
    //   y2 = aes_mult_02(y0)
    //   dec_byte0 = enc_byte0 ^ y2
    //
    // We can verify: aes_mult_02(y0) = enc_byte0 ^ dec_byte0
    // And we know enc_byte0 from the DUT.
    // We can compute y0_expected = ref_aes_mult_04(col0)
    // Then compute y2_expected = ref_aes_mult_02(y0_expected)
    // Then expected_dec_byte0 = enc_byte0 ^ y2_expected
    // This only works if ref_aes_mult_02 matches the DUT's aes_mult_02.
    //
    // Since we cannot guarantee ref_aes_mult_02 matches the DUT,
    // we must first verify ref_aes_mult_02 against the DUT.
    task automatic verify_aes_mult_02;
        integer i;
        reg [7:0] test_byte;
        reg [7:0] dut_result;
        reg [7:0] ref_result;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                test_byte = i[7:0];
                characterize_aes_mult_02(test_byte, dut_result);
                ref_result = ref_aes_mult_02(test_byte);
                if (dut_result !== ref_result) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_04] DUT aes_mult_02 does not match reference. Input=0x%02h, DUT=0x%02h, Ref=0x%02h",
                           test_byte, dut_result, ref_result);
                end
            end
        end
    endtask

    // Now we can safely test aes_mult_04 using the verified ref_aes_mult_02
    task automatic test_aes_mult_04_via_decryption(input [7:0] col0_val, input [7:0] col1_val,
                                                   input [7:0] col2_val, input [7:0] col3_val);
        reg [7:0] enc_byte0, enc_byte1, enc_byte2, enc_byte3;
        reg [7:0] dec_byte0, dec_byte1, dec_byte2, dec_byte3;
        reg [7:0] y0_input, y1_input;
        reg [7:0] expected_y0, expected_y1;
        reg [7:0] expected_y2;
        reg [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        reg [31:0] expected_dec;
        begin
            mix_in = {col3_val, col2_val, col1_val, col0_val};
            #1;

            // Extract observed encryption bytes
            enc_byte0 = mix_out_enc[7:0];
            enc_byte1 = mix_out_enc[15:8];
            enc_byte2 = mix_out_enc[23:16];
            enc_byte3 = mix_out_enc[31:24];

            // Compute expected y0, y1 using reference aes_mult_04
            y0_input = col0_val ^ col2_val;
            y1_input = col1_val ^ col3_val;
            expected_y0 = ref_aes_mult_04(y0_input);
            expected_y1 = ref_aes_mult_04(y1_input);

            // Compute expected y2 using verified ref_aes_mult_02
            expected_y2 = ref_aes_mult_02(expected_y0 ^ expected_y1);

            // Expected decryption output
            expected_dec_byte0 = enc_byte0 ^ expected_y2;
            expected_dec_byte1 = enc_byte1 ^ expected_y2;
            expected_dec_byte2 = enc_byte2 ^ expected_y2;
            expected_dec_byte3 = enc_byte3 ^ expected_y2;
            expected_dec = {expected_dec_byte3, expected_dec_byte2, expected_dec_byte1, expected_dec_byte0};

            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption mismatch. col0=0x%02h, col1=0x%02h, col2=0x%02h, col3=0x%02h, Expected=0x%08h, Got=0x%08h",
                       col0_val, col1_val, col2_val, col3_val, expected_dec, mix_out_dec);
            end
        end
    endtask

    // Test scenarios for y0_upper_bits (bits [7:6] of col0^col2)
    task automatic test_y0_upper_bits_scenarios;
        reg [7:0] test_byte;
        reg [1:0] upper_bits;
        integer i;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                upper_bits = i[1:0];
                // Test with all lower bits 0
                test_byte = {upper_bits, 6'b000000};
                // y0_input = test_byte (col0=test_byte, col2=0)
                test_aes_mult_04_via_decryption(test_byte, 8'h00, 8'h00, 8'h00);
                // y0_input = test_byte (col0=0, col2=test_byte)
                test_aes_mult_04_via_decryption(8'h00, 8'h00, test_byte, 8'h00);

                // Test with all lower bits 1
                test_byte = {upper_bits, 6'b111111};
                test_aes_mult_04_via_decryption(test_byte, 8'h00, 8'h00, 8'h00);
                test_aes_mult_04_via_decryption(8'h00, 8'h00, test_byte, 8'h00);
            end
        end
    endtask

    // Test scenarios for y1_upper_bits (bits [7:6] of col1^col3)
    task automatic test_y1_upper_bits_scenarios;
        reg [7:0] test_byte;
        reg [1:0] upper_bits;
        integer i;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                upper_bits = i[1:0];
                // Test with all lower bits 0
                test_byte = {upper_bits, 6'b000000};
                // y1_input = test_byte (col1=test_byte, col3=0)
                test_aes_mult_04_via_decryption(8'h00, test_byte, 8'h00, 8'h00);
                // y1_input = test_byte (col1=0, col3=test_byte)
                test_aes_mult_04_via_decryption(8'h00, 8'h00, 8'h00, test_byte);

                // Test with all lower bits 1
                test_byte = {upper_bits, 6'b111111};
                test_aes_mult_04_via_decryption(8'h00, test_byte, 8'h00, 8'h00);
                test_aes_mult_04_via_decryption(8'h00, 8'h00, 8'h00, test_byte);
            end
        end
    endtask

    // Exhaustive test of aes_mult_04 function through decryption path
    task automatic exhaustive_test;
        integer i;
        reg [7:0] test_byte;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                test_byte = i[7:0];
                // Test y0 path: col0 = test_byte, others 0
                test_aes_mult_04_via_decryption(test_byte, 8'h00, 8'h00, 8'h00);
                // Test y1 path: col1 = test_byte, others 0
                test_aes_mult_04_via_decryption(8'h00, test_byte, 8'h00, 8'h00);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mix_in = 32'h00000000;
        #10;

        // First, verify that our ref_aes_mult_02 matches the DUT's aes_mult_02
        $display("Verifying DUT aes_mult_02 against reference...");
        verify_aes_mult_02();

        // Test y0_upper_bits scenarios
        $display("Testing y0_upper_bits scenarios...");
        test_y0_upper_bits_scenarios();

        // Test y1_upper_bits scenarios
        $display("Testing y1_upper_bits scenarios...");
        test_y1_upper_bits_scenarios();

        // Exhaustive test of all 256 input values for both y0 and y1 paths
        $display("Running exhaustive test of aes_mult_04...");
        exhaustive_test();

        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end
endmodule
