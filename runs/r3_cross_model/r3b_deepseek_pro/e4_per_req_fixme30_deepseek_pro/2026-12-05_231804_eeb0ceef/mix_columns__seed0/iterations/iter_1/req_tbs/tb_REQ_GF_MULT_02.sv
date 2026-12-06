module tb_REQ_GF_MULT_02;
    // No ports for standalone testbench

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Function to compute expected aes_mult_02 result
    // This mirrors the DUT's internal function for verification
    function automatic [7:0] expected_aes_mult_02(input [7:0] byte_in);
        reg [7:0] result;
        begin
            result = byte_in << 1;
            if (byte_in[7])
                result = result ^ 8'h1b;
            expected_aes_mult_02 = result;
        end
    endfunction

    // Function to compute aes_mult_03 (2*x ^ x) for MixColumns
    function automatic [7:0] expected_aes_mult_03(input [7:0] byte_in);
        begin
            expected_aes_mult_03 = expected_aes_mult_02(byte_in) ^ byte_in;
        end
    endfunction

    // Task to compute expected MixColumns encryption output
    // Based on AES specification:
    // out[0] = 2*col[0] ^ 3*col[1] ^ col[2] ^ col[3]
    // out[1] = col[0] ^ 2*col[1] ^ 3*col[2] ^ col[3]
    // out[2] = col[0] ^ col[1] ^ 2*col[2] ^ 3*col[3]
    // out[3] = 3*col[0] ^ col[1] ^ col[2] ^ 2*col[3]
    function automatic [31:0] compute_expected_enc(input [31:0] col_word);
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] r0, r1, r2, r3;
        begin
            // Extract bytes from the 32-bit word
            // DUT extracts col[0] from bits [7:0], col[1] from [15:8],
            // col[2] from [23:16], col[3] from [31:24]
            c0 = col_word[7:0];
            c1 = col_word[15:8];
            c2 = col_word[23:16];
            c3 = col_word[31:24];

            // Compute each output byte using AES MixColumns formulas
            r0 = expected_aes_mult_02(c0) ^ expected_aes_mult_03(c1) ^ c2 ^ c3;
            r1 = c0 ^ expected_aes_mult_02(c1) ^ expected_aes_mult_03(c2) ^ c3;
            r2 = c0 ^ c1 ^ expected_aes_mult_02(c2) ^ expected_aes_mult_03(c3);
            r3 = expected_aes_mult_03(c0) ^ c1 ^ c2 ^ expected_aes_mult_02(c3);

            compute_expected_enc = {r3, r2, r1, r0};
        end
    endfunction

    // Task to test a single byte value placed in all four column positions
    task automatic test_single_byte(input [7:0] byte_val);
        reg [31:0] expected_enc;
        reg [7:0]  mult_result;
        integer    pos;
        begin
            mult_result = expected_aes_mult_02(byte_val);

            // Test each byte position in the column independently
            for (pos = 0; pos < 4; pos = pos + 1) begin
                // Place test byte at position 'pos', zero elsewhere
                mix_in = 32'h00000000;
                mix_in[(pos*8)+:8] = byte_val;

                // Allow combinational logic to settle
                #1;

                // Compute expected encryption output using the correct AES formulas
                expected_enc = compute_expected_enc(mix_in);

                // Check encryption output
                if (mix_out_enc !== expected_enc) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] For byte=0x%02h at pos=%0d, expected mix_out_enc=0x%08h, got 0x%08h",
                           byte_val, pos, expected_enc, mix_out_enc);
                end

                // Verify that the decryption output is not undefined
                if (mix_out_dec === 32'hxxxxxxxx) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] Decryption output is undefined for byte=0x%02h at pos=%0d",
                           byte_val, pos);
                end
            end
        end
    endtask

    // Task to test all bytes with MSB set (0x80 to 0xFF)
    task automatic test_msb_set();
        reg [7:0] byte_val;
        begin
            for (byte_val = 8'h80; byte_val <= 8'hFF; byte_val = byte_val + 1) begin
                test_single_byte(byte_val);
            end
        end
    endtask

    // Task to test all bytes with MSB clear (0x00 to 0x7F)
    task automatic test_msb_clear();
        reg [7:0] byte_val;
        begin
            for (byte_val = 8'h00; byte_val <= 8'h7F; byte_val = byte_val + 1) begin
                test_single_byte(byte_val);
            end
        end
    endtask

    // Task to test specific corner cases
    task automatic test_corner_cases();
        begin
            // Test zero
            test_single_byte(8'h00);

            // Test 0x01 (minimum non-zero with MSB clear)
            test_single_byte(8'h01);

            // Test 0x7F (maximum with MSB clear)
            test_single_byte(8'h7F);

            // Test 0x80 (minimum with MSB set)
            test_single_byte(8'h80);

            // Test 0xFF (maximum with MSB set)
            test_single_byte(8'hFF);

            // Test 0x1b (the reduction polynomial constant)
            test_single_byte(8'h1b);

            // Test 0x8d (arbitrary value with MSB set)
            test_single_byte(8'h8d);

            // Test 0x36 (arbitrary value with MSB clear)
            test_single_byte(8'h36);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mix_in = 32'h00000000;

        $display("Starting REQ_GF_MULT_02 verification...");

        // Test corner cases first
        test_corner_cases();

        // Test all bytes with MSB clear
        test_msb_clear();

        // Test all bytes with MSB set
        test_msb_set();

        // If we reach here, all tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
