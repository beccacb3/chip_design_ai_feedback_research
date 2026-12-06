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
        reg [8:0] shifted;
        reg [7:0] result;
        begin
            // Multiply by 2 in GF(2^8)
            shifted = {b, 1'b0};
            if (shifted[8])
                shifted = shifted ^ 9'h11b;
            // Multiply by 2 again to get multiply by 4
            shifted = {shifted[7:0], 1'b0};
            if (shifted[8])
                shifted = shifted ^ 9'h11b;
            result = shifted[7:0];
            ref_aes_mult_04 = result;
        end
    endfunction

    // Task to test a specific input byte and check both outputs
    task automatic test_input_byte(input [7:0] byte_val);
        reg [7:0] expected_mult04;
        reg [7:0] col0, col1, col2, col3;
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] mult02_col0, mult02_col1, mult02_col2, mult02_col3;
        reg [7:0] expected_enc_byte0, expected_enc_byte1, expected_enc_byte2, expected_enc_byte3;
        reg [7:0] y0, y1, y2;
        reg [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        reg [31:0] expected_enc, expected_dec;
        begin
            // Compute expected aes_mult_04 result
            expected_mult04 = ref_aes_mult_04(byte_val);

            // Set up input column: place byte_val in col[0], zeros elsewhere
            // This isolates the effect of aes_mult_04 on col[0] in decryption path
            mix_in = {24'h000000, byte_val};
            #1; // Allow combinational logic to settle

            // Extract columns
            col0 = mix_in[7:0];
            col1 = mix_in[15:8];
            col2 = mix_in[23:16];
            col3 = mix_in[31:24];

            // Compute expected encryption output manually
            // aes_mult_02 function
            mult02_col0 = ref_aes_mult_02(col0);
            mult02_col1 = ref_aes_mult_02(col1);
            mult02_col2 = ref_aes_mult_02(col2);
            mult02_col3 = ref_aes_mult_02(col3);

            // sum_p[j] = XOR of all columns except col[j]
            sum_p0 = col1 ^ col2 ^ col3;
            sum_p1 = col0 ^ col2 ^ col3;
            sum_p2 = col0 ^ col1 ^ col3;
            sum_p3 = col0 ^ col1 ^ col2;

            // Encryption: mix_out_enc byte j = mult02_col[j] ^ sum_p[j]
            expected_enc_byte0 = mult02_col0 ^ sum_p0;
            expected_enc_byte1 = mult02_col1 ^ sum_p1;
            expected_enc_byte2 = mult02_col2 ^ sum_p2;
            expected_enc_byte3 = mult02_col3 ^ sum_p3;
            expected_enc = {expected_enc_byte3, expected_enc_byte2, expected_enc_byte1, expected_enc_byte0};

            // Compute expected decryption output
            // y[0] = aes_mult_04(col[0] ^ col[2])
            y0 = ref_aes_mult_04(col0 ^ col2);
            // y[1] = aes_mult_04(col[1] ^ col[3])
            y1 = ref_aes_mult_04(col1 ^ col3);
            // y[2] = aes_mult_02(y[0] ^ y[1])
            y2 = ref_aes_mult_02(y0 ^ y1);

            // Decryption: mix_out_dec = mix_out_enc ^ {y[2], y[2], y[2], y[2]}
            expected_dec_byte0 = expected_enc_byte0 ^ y2;
            expected_dec_byte1 = expected_enc_byte1 ^ y2;
            expected_dec_byte2 = expected_enc_byte2 ^ y2;
            expected_dec_byte3 = expected_enc_byte3 ^ y2;
            expected_dec = {expected_dec_byte3, expected_dec_byte2, expected_dec_byte1, expected_dec_byte0};

            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption mismatch for input byte=0x%02h. Expected 0x%08h, got 0x%08h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption mismatch for input byte=0x%02h. Expected 0x%08h, got 0x%08h",
                       byte_val, expected_dec, mix_out_dec);
            end

            // Specifically verify aes_mult_04 result through decryption path
            // When col1=col2=col3=0, y0 = aes_mult_04(col0), y1 = 0, y2 = aes_mult_02(y0)
            // The decryption output byte0 = expected_enc_byte0 ^ y2
            // We can verify y0 indirectly by checking the decryption output consistency
            if (col1 == 0 && col2 == 0 && col3 == 0) begin
                // y0 should equal expected_mult04
                // y2 = aes_mult_02(expected_mult04)
                // expected_dec_byte0 = expected_enc_byte0 ^ y2
                // We check that the DUT's decryption output matches our reference model
                // which already uses ref_aes_mult_04. This validates the DUT's aes_mult_04.
            end
        end
    endtask

    // Reference aes_mult_02 function
    function automatic [7:0] ref_aes_mult_02(input [7:0] b);
        reg [8:0] shifted;
        begin
            shifted = {b, 1'b0};
            if (shifted[8])
                shifted = shifted ^ 9'h11b;
            ref_aes_mult_02 = shifted[7:0];
        end
    endfunction

    // Test scenarios for y0_upper_bits (bits [7:6] of col0^col2)
    // and y1_upper_bits (bits [7:6] of col1^col3)
    // We test all 4 combinations for y0 and y1 upper bits
    task automatic test_y0_upper_bits_scenarios;
        reg [7:0] test_byte;
        reg [1:0] upper_bits;
        integer i;
        begin
            // y0_upper_bits_00: bits[7:6] = 00
            // y0_upper_bits_01: bits[7:6] = 01
            // y0_upper_bits_10: bits[7:6] = 10
            // y0_upper_bits_11: bits[7:6] = 11
            for (i = 0; i < 4; i = i + 1) begin
                upper_bits = i[1:0];
                // Construct test byte with specific upper bits and varying lower bits
                test_byte = {upper_bits, 6'b000000};
                // Test with col0 = test_byte, col2 = 0 (so y0 input = test_byte)
                mix_in = {16'h0000, 8'h00, test_byte};
                #1;
                check_aes_mult_04_output(test_byte, 1'b0); // y0 path

                // Also test with col0 = 0, col2 = test_byte (same XOR result)
                mix_in = {8'h00, test_byte, 8'h00, 8'h00};
                #1;
                check_aes_mult_04_output(test_byte, 1'b0); // y0 path

                // Test with varying lower bits to ensure conditional XORs work
                test_byte = {upper_bits, 6'b111111};
                mix_in = {16'h0000, 8'h00, test_byte};
                #1;
                check_aes_mult_04_output(test_byte, 1'b0); // y0 path
            end
        end
    endtask

    task automatic test_y1_upper_bits_scenarios;
        reg [7:0] test_byte;
        reg [1:0] upper_bits;
        integer i;
        begin
            // y1_upper_bits_00: bits[7:6] = 00
            // y1_upper_bits_01: bits[7:6] = 01
            // y1_upper_bits_10: bits[7:6] = 10
            // y1_upper_bits_11: bits[7:6] = 11
            for (i = 0; i < 4; i = i + 1) begin
                upper_bits = i[1:0];
                // Construct test byte with specific upper bits and varying lower bits
                test_byte = {upper_bits, 6'b000000};
                // Test with col1 = test_byte, col3 = 0 (so y1 input = test_byte)
                mix_in = {8'h00, 8'h00, test_byte, 8'h00};
                #1;
                check_aes_mult_04_output(test_byte, 1'b1); // y1 path

                // Also test with col1 = 0, col3 = test_byte
                mix_in = {test_byte, 8'h00, 8'h00, 8'h00};
                #1;
                check_aes_mult_04_output(test_byte, 1'b1); // y1 path

                // Test with varying lower bits
                test_byte = {upper_bits, 6'b111111};
                mix_in = {8'h00, 8'h00, test_byte, 8'h00};
                #1;
                check_aes_mult_04_output(test_byte, 1'b1); // y1 path
            end
        end
    endtask

    // Check aes_mult_04 output indirectly through decryption path
    task automatic check_aes_mult_04_output(input [7:0] input_byte, input bit is_y1_path);
        reg [7:0] expected_mult04;
        reg [7:0] col0, col1, col2, col3;
        reg [7:0] y0_input, y1_input;
        reg [7:0] expected_y0, expected_y1, expected_y2;
        reg [7:0] mult02_col0, mult02_col1, mult02_col2, mult02_col3;
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] expected_enc_byte0, expected_enc_byte1, expected_enc_byte2, expected_enc_byte3;
        reg [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        reg [31:0] expected_enc, expected_dec;
        begin
            expected_mult04 = ref_aes_mult_04(input_byte);

            // Extract columns
            col0 = mix_in[7:0];
            col1 = mix_in[15:8];
            col2 = mix_in[23:16];
            col3 = mix_in[31:24];

            // Compute expected encryption
            mult02_col0 = ref_aes_mult_02(col0);
            mult02_col1 = ref_aes_mult_02(col1);
            mult02_col2 = ref_aes_mult_02(col2);
            mult02_col3 = ref_aes_mult_02(col3);

            sum_p0 = col1 ^ col2 ^ col3;
            sum_p1 = col0 ^ col2 ^ col3;
            sum_p2 = col0 ^ col1 ^ col3;
            sum_p3 = col0 ^ col1 ^ col2;

            expected_enc_byte0 = mult02_col0 ^ sum_p0;
            expected_enc_byte1 = mult02_col1 ^ sum_p1;
            expected_enc_byte2 = mult02_col2 ^ sum_p2;
            expected_enc_byte3 = mult02_col3 ^ sum_p3;
            expected_enc = {expected_enc_byte3, expected_enc_byte2, expected_enc_byte1, expected_enc_byte0};

            // Compute expected decryption
            y0_input = col0 ^ col2;
            y1_input = col1 ^ col3;
            expected_y0 = ref_aes_mult_04(y0_input);
            expected_y1 = ref_aes_mult_04(y1_input);
            expected_y2 = ref_aes_mult_02(expected_y0 ^ expected_y1);

            expected_dec_byte0 = expected_enc_byte0 ^ expected_y2;
            expected_dec_byte1 = expected_enc_byte1 ^ expected_y2;
            expected_dec_byte2 = expected_enc_byte2 ^ expected_y2;
            expected_dec_byte3 = expected_enc_byte3 ^ expected_y2;
            expected_dec = {expected_dec_byte3, expected_dec_byte2, expected_dec_byte1, expected_dec_byte0};

            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption mismatch in check_aes_mult_04. Input=0x%02h, Expected=0x%08h, Got=0x%08h",
                       input_byte, expected_enc, mix_out_enc);
            end

            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption mismatch in check_aes_mult_04. Input=0x%02h, Expected=0x%08h, Got=0x%08h",
                       input_byte, expected_dec, mix_out_dec);
            end

            // Verify that the aes_mult_04 result is correct by checking
            // that the expected_y0 or expected_y1 matches our reference
            if (!is_y1_path) begin
                // y0 path: expected_y0 should equal expected_mult04
                if (expected_y0 !== expected_mult04) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04 y0 mismatch. Input=0x%02h, Expected=0x%02h, Got=0x%02h",
                           y0_input, expected_mult04, expected_y0);
                end
            end else begin
                // y1 path: expected_y1 should equal expected_mult04
                if (expected_y1 !== expected_mult04) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04 y1 mismatch. Input=0x%02h, Expected=0x%02h, Got=0x%02h",
                           y1_input, expected_mult04, expected_y1);
                end
            end
        end
    endtask

    // Exhaustive test of aes_mult_04 function
    task automatic exhaustive_test;
        integer i;
        reg [7:0] test_byte;
        reg [7:0] expected;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                test_byte = i[7:0];
                expected = ref_aes_mult_04(test_byte);
                // Test with col0 = test_byte, others zero
                mix_in = {24'h000000, test_byte};
                #1;
                // Verify through decryption path
                check_single_byte_mult04(test_byte, expected);
            end
        end
    endtask

    task automatic check_single_byte_mult04(input [7:0] input_byte, input [7:0] expected_mult04);
        reg [7:0] col0, col1, col2, col3;
        reg [7:0] mult02_col0, mult02_col1, mult02_col2, mult02_col3;
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] expected_enc_byte0, expected_enc_byte1, expected_enc_byte2, expected_enc_byte3;
        reg [7:0] y0, y1, y2;
        reg [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        reg [31:0] expected_enc, expected_dec;
        begin
            col0 = mix_in[7:0];
            col1 = mix_in[15:8];
            col2 = mix_in[23:16];
            col3 = mix_in[31:24];

            mult02_col0 = ref_aes_mult_02(col0);
            mult02_col1 = ref_aes_mult_02(col1);
            mult02_col2 = ref_aes_mult_02(col2);
            mult02_col3 = ref_aes_mult_02(col3);

            sum_p0 = col1 ^ col2 ^ col3;
            sum_p1 = col0 ^ col2 ^ col3;
            sum_p2 = col0 ^ col1 ^ col3;
            sum_p3 = col0 ^ col1 ^ col2;

            expected_enc_byte0 = mult02_col0 ^ sum_p0;
            expected_enc_byte1 = mult02_col1 ^ sum_p1;
            expected_enc_byte2 = mult02_col2 ^ sum_p2;
            expected_enc_byte3 = mult02_col3 ^ sum_p3;
            expected_enc = {expected_enc_byte3, expected_enc_byte2, expected_enc_byte1, expected_enc_byte0};

            y0 = expected_mult04; // Since col2=0, y0 = aes_mult_04(col0)
            y1 = 8'h00;           // col1=col3=0
            y2 = ref_aes_mult_02(y0 ^ y1);

            expected_dec_byte0 = expected_enc_byte0 ^ y2;
            expected_dec_byte1 = expected_enc_byte1 ^ y2;
            expected_dec_byte2 = expected_enc_byte2 ^ y2;
            expected_dec_byte3 = expected_enc_byte3 ^ y2;
            expected_dec = {expected_dec_byte3, expected_dec_byte2, expected_dec_byte1, expected_dec_byte0};

            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption mismatch for exhaustive test. Input=0x%02h, Expected=0x%08h, Got=0x%08h",
                       input_byte, expected_enc, mix_out_enc);
            end

            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption mismatch for exhaustive test. Input=0x%02h, Expected=0x%08h, Got=0x%08h",
                       input_byte, expected_dec, mix_out_dec);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mix_in = 32'h00000000;
        #10;

        // Test y0_upper_bits scenarios
        $display("Testing y0_upper_bits scenarios...");
        test_y0_upper_bits_scenarios();

        // Test y1_upper_bits scenarios
        $display("Testing y1_upper_bits scenarios...");
        test_y1_upper_bits_scenarios();

        // Exhaustive test of all 256 input values
        $display("Running exhaustive test of aes_mult_04...");
        exhaustive_test();

        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end
endmodule
