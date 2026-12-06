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

    // ------------------------------------------------------------
    // Reference functions for GF(2^8) multiplication by 2 and 4
    // ------------------------------------------------------------
    function automatic [7:0] gf_mul_02(input [7:0] b);
        reg [7:0] result;
        begin
            result = {b[6:0], 1'b0};
            if (b[7])
                result = result ^ 8'h1b;
            gf_mul_02 = result;
        end
    endfunction

    function automatic [7:0] gf_mul_04(input [7:0] b);
        reg [7:0] temp;
        reg [7:0] result;
        begin
            temp = gf_mul_02(b);
            result = gf_mul_02(temp);
            gf_mul_04 = result;
        end
    endfunction

    // ------------------------------------------------------------
    // Word-level AES MixColumns reference model
    // Applies the standard AES MixColumns matrix to a 32-bit column.
    // Input: 4 bytes packed as {b0, b1, b2, b3} (MSB to LSB)
    // Output: 4 bytes packed as {r0, r1, r2, r3}
    // ------------------------------------------------------------
    function automatic [31:0] ref_mix_columns_enc(input [31:0] col);
        reg [7:0] b0, b1, b2, b3;
        reg [7:0] r0, r1, r2, r3;
        begin
            b0 = col[31:24];
            b1 = col[23:16];
            b2 = col[15:8];
            b3 = col[7:0];

            r0 = gf_mul_02(b0) ^ gf_mul_02(b1) ^ b1 ^ b2 ^ b3;
            r1 = b0 ^ gf_mul_02(b1) ^ gf_mul_02(b2) ^ b2 ^ b3;
            r2 = b0 ^ b1 ^ gf_mul_02(b2) ^ gf_mul_02(b3) ^ b3;
            r3 = gf_mul_02(b0) ^ b0 ^ b1 ^ b2 ^ gf_mul_02(b3);

            ref_mix_columns_enc = {r0, r1, r2, r3};
        end
    endfunction

    // ------------------------------------------------------------
    // Word-level AES InvMixColumns reference model
    // Applies the standard AES inverse MixColumns matrix.
    // ------------------------------------------------------------
    function automatic [31:0] ref_mix_columns_dec(input [31:0] col);
        reg [7:0] b0, b1, b2, b3;
        reg [7:0] r0, r1, r2, r3;
        begin
            b0 = col[31:24];
            b1 = col[23:16];
            b2 = col[15:8];
            b3 = col[7:0];

            r0 = gf_mul_04(b0) ^ gf_mul_02(b0) ^ gf_mul_04(b1) ^ gf_mul_02(b1) ^
                 gf_mul_04(b2) ^ gf_mul_02(b2) ^ gf_mul_04(b3) ^ gf_mul_02(b3) ^
                 b0 ^ b1 ^ b2 ^ b3;
            // Simplified standard InvMixColumns matrix multiplication:
            // {0e, 0b, 0d, 09}
            // {09, 0e, 0b, 0d}
            // {0d, 09, 0e, 0b}
            // {0b, 0d, 09, 0e}
            // Using gf_mul_04 and gf_mul_02 to build multipliers:
            // 0e = 0x0E = 14 = 8+4+2 = gf_mul_02(gf_mul_02(gf_mul_02(b))) ^ gf_mul_02(gf_mul_02(b)) ^ gf_mul_02(b)
            // 0b = 0x0B = 11 = 8+2+1 = gf_mul_02(gf_mul_02(gf_mul_02(b))) ^ gf_mul_02(b) ^ b
            // 0d = 0x0D = 13 = 8+4+1 = gf_mul_02(gf_mul_02(gf_mul_02(b))) ^ gf_mul_02(gf_mul_02(b)) ^ b
            // 09 = 0x09 = 9  = 8+1   = gf_mul_02(gf_mul_02(gf_mul_02(b))) ^ b
            // We'll compute these explicitly using gf_mul_02 and gf_mul_04.
            r0 = gf_mul_04(gf_mul_02(b0)) ^ gf_mul_04(b0) ^ gf_mul_02(b0) ^   // 0e*b0
                 gf_mul_04(gf_mul_02(b1)) ^ gf_mul_02(b1) ^ b1 ^             // 0b*b1
                 gf_mul_04(gf_mul_02(b2)) ^ gf_mul_04(b2) ^ b2 ^             // 0d*b2
                 gf_mul_04(gf_mul_02(b3)) ^ b3;                              // 09*b3

            r1 = gf_mul_04(gf_mul_02(b0)) ^ b0 ^                             // 09*b0
                 gf_mul_04(gf_mul_02(b1)) ^ gf_mul_04(b1) ^ gf_mul_02(b1) ^ // 0e*b1
                 gf_mul_04(gf_mul_02(b2)) ^ gf_mul_02(b2) ^ b2 ^             // 0b*b2
                 gf_mul_04(gf_mul_02(b3)) ^ gf_mul_04(b3) ^ b3;              // 0d*b3

            r2 = gf_mul_04(gf_mul_02(b0)) ^ gf_mul_04(b0) ^ b0 ^             // 0d*b0
                 gf_mul_04(gf_mul_02(b1)) ^ b1 ^                             // 09*b1
                 gf_mul_04(gf_mul_02(b2)) ^ gf_mul_04(b2) ^ gf_mul_02(b2) ^ // 0e*b2
                 gf_mul_04(gf_mul_02(b3)) ^ gf_mul_02(b3) ^ b3;              // 0b*b3

            r3 = gf_mul_04(gf_mul_02(b0)) ^ gf_mul_02(b0) ^ b0 ^             // 0b*b0
                 gf_mul_04(gf_mul_02(b1)) ^ gf_mul_04(b1) ^ b1 ^             // 0d*b1
                 gf_mul_04(gf_mul_02(b2)) ^ b2 ^                             // 09*b2
                 gf_mul_04(gf_mul_02(b3)) ^ gf_mul_04(b3) ^ gf_mul_02(b3);  // 0e*b3

            ref_mix_columns_dec = {r0, r1, r2, r3};
        end
    endfunction

    // ------------------------------------------------------------
    // Task to test a specific 32-bit input column
    // ------------------------------------------------------------
    task automatic test_column(input [31:0] col);
        reg [31:0] expected_enc;
        reg [31:0] expected_dec;
        begin
            mix_in = col;
            #1; // allow combinational logic to settle

            expected_enc = ref_mix_columns_enc(col);
            expected_dec = ref_mix_columns_dec(col);

            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption output mismatch for input 0x%08h. Expected: 0x%08h, Got: 0x%08h",
                       col, expected_enc, mix_out_enc);
            end

            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption output mismatch for input 0x%08h. Expected: 0x%08h, Got: 0x%08h",
                       col, expected_dec, mix_out_dec);
            end
        end
    endtask

    // ------------------------------------------------------------
    // Test scenarios
    // ------------------------------------------------------------
    initial begin
        // The aes_mult_04 function is exercised internally during decryption.
        // We test it by applying various input columns and checking both
        // encryption and decryption outputs against the word-level reference model.
        // The reference model uses gf_mul_04, which is the golden model for aes_mult_04.
        // The scenarios below cover different upper bits (bits 7 and 6) of the
        // operands that feed into aes_mult_04 inside the DUT.
        // The DUT computes y0 = aes_mult_04(col[0] ^ col[1]) and
        // y1 = aes_mult_04(col[2] ^ col[3]).
        // By choosing col values such that col[0]^col[1] and col[2]^col[3] have
        // specific upper bits, we exercise the conditional XOR paths in aes_mult_04.

        // y0_upper_bits_00: col[0]^col[1] = 0x00 (bits 7:6 = 00)
        // Set all bytes to 0x00
        test_column(32'h00000000);

        // y0_upper_bits_01: col[0]^col[1] = 0x40 (bits 7:6 = 01)
        // Set col[0]=0x40, col[1]=0x00, col[2]=0x00, col[3]=0x00
        test_column(32'h40000000);

        // y0_upper_bits_10: col[0]^col[1] = 0x80 (bits 7:6 = 10)
        test_column(32'h80000000);

        // y0_upper_bits_11: col[0]^col[1] = 0xC0 (bits 7:6 = 11)
        test_column(32'hC0000000);

        // y1_upper_bits_00: col[2]^col[3] = 0x00
        // Already covered by 0x00000000, but also test with non-zero col[0],col[1]
        test_column(32'h12340000);

        // y1_upper_bits_01: col[2]^col[3] = 0x40
        test_column(32'h00004000);

        // y1_upper_bits_10: col[2]^col[3] = 0x80
        test_column(32'h00008000);

        // y1_upper_bits_11: col[2]^col[3] = 0xC0
        test_column(32'h0000C000);

        // Additional corner cases to thoroughly exercise gf_mul_04
        // All bits set
        test_column(32'hFFFFFFFF);
        // Alternating bits
        test_column(32'h55555555);
        test_column(32'hAAAAAAAA);
        // Single bit set in various positions
        test_column(32'h01010101);
        test_column(32'h02020202);
        test_column(32'h04040404);
        test_column(32'h08080808);
        test_column(32'h10101010);
        test_column(32'h20202020);
        test_column(32'h40404040);
        test_column(32'h80808080);
        // Random patterns
        test_column(32'h3C7E5A99);
        test_column(32'hA5C3F00F);
        test_column(32'h0F0F0F0F);
        test_column(32'hF0F0F0F0);
        test_column(32'h1B1B1B1B); // irreducible polynomial constant
        test_column(32'h36363636); // 0x36 used in aes_mult_04 conditional XOR

        // All tests passed
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
