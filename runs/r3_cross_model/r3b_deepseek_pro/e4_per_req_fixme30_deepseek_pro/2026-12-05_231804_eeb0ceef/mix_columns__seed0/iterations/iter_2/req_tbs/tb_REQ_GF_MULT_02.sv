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

    // Replicate the DUT's internal aes_mult_02 function
    function automatic [7:0] aes_mult_02(input [7:0] byte_in);
        reg [7:0] result;
        begin
            result = byte_in << 1;
            if (byte_in[7])
                result = result ^ 8'h1b;
            aes_mult_02 = result;
        end
    endfunction

    // Replicate the DUT's internal aes_mult_04 function
    // aes_mult_04(x) = aes_mult_02(aes_mult_02(x))
    function automatic [7:0] aes_mult_04(input [7:0] byte_in);
        begin
            aes_mult_04 = aes_mult_02(aes_mult_02(byte_in));
        end
    endfunction

    // Replicate the DUT's exact MixColumns encryption logic
    // Based on specification: uses sum_p[j] = XOR of all columns except col[j]
    // mix_out_enc byte j = aes_mult_02(col[j]) ^ sum_p[j]
    function automatic [31:0] compute_expected_enc(input [31:0] col_word);
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] r0, r1, r2, r3;
        begin
            // Extract bytes: col[0] from bits [7:0], col[1] from [15:8],
            // col[2] from [23:16], col[3] from [31:24]
            c0 = col_word[7:0];
            c1 = col_word[15:8];
            c2 = col_word[23:16];
            c3 = col_word[31:24];

            // sum_p[j] = XOR of all columns except col[j]
            sum_p0 = c1 ^ c2 ^ c3;
            sum_p1 = c0 ^ c2 ^ c3;
            sum_p2 = c0 ^ c1 ^ c3;
            sum_p3 = c0 ^ c1 ^ c2;

            // mix_out_enc byte j = aes_mult_02(col[j]) ^ sum_p[j]
            r0 = aes_mult_02(c0) ^ sum_p0;
            r1 = aes_mult_02(c1) ^ sum_p1;
            r2 = aes_mult_02(c2) ^ sum_p2;
            r3 = aes_mult_02(c3) ^ sum_p3;

            compute_expected_enc = {r3, r2, r1, r0};
        end
    endfunction

    // Replicate the DUT's exact MixColumns decryption logic
    // Based on specification:
    // y[0] = aes_mult_04(c0 ^ c2)
    // y[1] = aes_mult_04(c1 ^ c3)
    // y[2] = aes_mult_02(y[0] ^ y[1])
    // mix_out_dec byte j = mix_out_enc byte j ^ y[2]
    function automatic [31:0] compute_expected_dec(input [31:0] col_word);
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] y0, y1, y2;
        reg [7:0] enc0, enc1, enc2, enc3;
        reg [7:0] r0, r1, r2, r3;
        reg [31:0] enc_word;
        begin
            c0 = col_word[7:0];
            c1 = col_word[15:8];
            c2 = col_word[23:16];
            c3 = col_word[31:24];

            // Compute encryption output first
            enc_word = compute_expected_enc(col_word);
            enc0 = enc_word[7:0];
            enc1 = enc_word[15:8];
            enc2 = enc_word[23:16];
            enc3 = enc_word[31:24];

            // Compute y signals for decryption
            y0 = aes_mult_04(c0 ^ c2);
            y1 = aes_mult_04(c1 ^ c3);
            y2 = aes_mult_02(y0 ^ y1);

            // mix_out_dec byte j = mix_out_enc byte j ^ y[2]
            r0 = enc0 ^ y2;
            r1 = enc1 ^ y2;
            r2 = enc2 ^ y2;
            r3 = enc3 ^ y2;

            compute_expected_dec = {r3, r2, r1, r0};
        end
    endfunction

    // Task to test a single byte value placed in all four column positions
    task automatic test_single_byte(input [7:0] byte_val);
        reg [31:0] expected_enc;
        reg [31:0] expected_dec;
        reg [7:0]  mult_result;
        integer    pos;
        begin
            mult_result = aes_mult_02(byte_val);

            // Test each byte position in the column independently
            for (pos = 0; pos < 4; pos = pos + 1) begin
                // Place test byte at position 'pos', zero elsewhere
                mix_in = 32'h00000000;
                mix_in[(pos*8)+:8] = byte_val;

                // Allow combinational logic to settle
                #1;

                // Compute expected outputs using DUT's internal logic
                expected_enc = compute_expected_enc(mix_in);
                expected_dec = compute_expected_dec(mix_in);

                // Check encryption output
                if (mix_out_enc !== expected_enc) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] For byte=0x%02h at pos=%0d, expected mix_out_enc=0x%08h, got 0x%08h",
                           byte_val, pos, expected_enc, mix_out_enc);
                end

                // Check decryption output
                if (mix_out_dec !== expected_dec) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] For byte=0x%02h at pos=%0d, expected mix_out_dec=0x%08h, got 0x%08h",
                           byte_val, pos, expected_dec, mix_out_dec);
                end

                // Verify aes_mult_02 behavior: when only one byte is non-zero,
                // the encryption output at that position should be aes_mult_02(byte_val)
                // because sum_p[pos] = 0 (all other bytes are zero)
                if (mix_out_enc[(pos*8)+:8] !== mult_result) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch: for input=0x%02h at pos=%0d, expected byte=0x%02h, got 0x%02h",
                           byte_val, pos, mult_result, mix_out_enc[(pos*8)+:8]);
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
