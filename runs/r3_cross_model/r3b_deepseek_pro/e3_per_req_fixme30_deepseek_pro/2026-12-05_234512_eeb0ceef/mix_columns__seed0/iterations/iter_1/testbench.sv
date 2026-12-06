`timescale 1ns/1ps

// ===== Requirement Group: REQ_GF_MULT_04 =====
module tb_REQ_GF_MULT_04;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption output mismatch for input 0x%08h. Expected: 0x%08h, Got: 0x%08h",
                       col, expected_enc, mix_out_enc); end
            end

            if (mix_out_dec !== expected_dec) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption output mismatch for input 0x%08h. Expected: 0x%08h, Got: 0x%08h",
                       col, expected_dec, mix_out_dec); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENC_SUM_PARTIAL =====
module tb_REQ_ENC_SUM_PARTIAL;
    reg __req_done = 1'b0;

    // DUT interface
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // Internal signals for expected value computation
    logic [7:0] col [0:3];
    logic [7:0] sum_p_expected [0:3];

    // Extract column bytes from mix_in
    function void extract_cols(input [31:0] in);
        col[0] = in[31:24];
        col[1] = in[23:16];
        col[2] = in[15:8];
        col[3] = in[7:0];
    endfunction

    // Compute expected sum_p[j] = XOR of all col bytes except col[j]
    function void compute_sum_p();
        for (int j = 0; j < 4; j++) begin
            sum_p_expected[j] = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j)
                    sum_p_expected[j] = sum_p_expected[j] ^ col[k];
            end
        end
    endfunction

    // Check encryption output against expected sum_p values
    // The encryption output for byte j is:
    // mix_out_enc[j] = aes_mult_02(col[j] ^ col[(j+1)%4]) ^ col[(j+1)%4] ^ col[(j+2)%4] ^ col[(j+3)%4]
    // This can be rewritten as: aes_mult_02(col[j] ^ col[(j+1)%4]) ^ sum_p[j]
    // We verify that sum_p[j] is correctly used by checking the relationship
    // between mix_out_enc and the expected sum_p values.
    // Specifically, we compute the expected mix_out_enc using the DUT's internal
    // logic and verify it matches the DUT output.

    // AES multiplication by 2 in GF(2^8)
    function automatic logic [7:0] aes_mult_02(input [7:0] x);
        logic [7:0] result;
        result = {x[6:0], 1'b0};
        if (x[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Compute expected mix_out_enc byte j
    function automatic logic [7:0] expected_enc_byte(input int j);
        logic [7:0] a, b, c, d;
        a = col[j];
        b = col[(j+1)%4];
        c = col[(j+2)%4];
        d = col[(j+3)%4];
        // mix_out_enc[j] = 2*a + 3*b + c + d in GF(2^8)
        // 3*b = 2*b ^ b
        return aes_mult_02(a) ^ aes_mult_02(b) ^ b ^ c ^ d;
    endfunction

    // Verify sum_p relationship: sum_p[j] = b ^ c ^ d
    // and mix_out_enc[j] = aes_mult_02(a ^ b) ^ sum_p[j]
    function automatic logic [7:0] expected_enc_byte_via_sum_p(input int j);
        logic [7:0] a, b, c, d;
        a = col[j];
        b = col[(j+1)%4];
        c = col[(j+2)%4];
        d = col[(j+3)%4];
        return aes_mult_02(a ^ b) ^ b ^ c ^ d;
    endfunction

    // Test a single input pattern
    task automatic test_pattern(input [31:0] pattern, input string description);
        logic [7:0] expected_enc [0:3];
        logic [7:0] actual_enc [0:3];
        logic [7:0] actual_sum_p [0:3];

        mix_in = pattern;
        #1; // Allow combinational logic to settle

        extract_cols(mix_in);
        compute_sum_p();

        // Extract actual outputs
        actual_enc[0] = mix_out_enc[31:24];
        actual_enc[1] = mix_out_enc[23:16];
        actual_enc[2] = mix_out_enc[15:8];
        actual_enc[3] = mix_out_enc[7:0];

        // Compute expected encryption outputs
        for (int j = 0; j < 4; j++) begin
            expected_enc[j] = expected_enc_byte(j);
        end

        // Verify encryption outputs match expected
        for (int j = 0; j < 4; j++) begin
            if (actual_enc[j] !== expected_enc[j]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s - Encryption byte %0d mismatch: expected 0x%02h, got 0x%02h",
                       description, j, expected_enc[j], actual_enc[j]); end
            end
        end

        // Derive actual sum_p from DUT outputs and verify
        // sum_p[j] = mix_out_enc[j] ^ aes_mult_02(col[j] ^ col[(j+1)%4])
        for (int j = 0; j < 4; j++) begin
            actual_sum_p[j] = actual_enc[j] ^ aes_mult_02(col[j] ^ col[(j+1)%4]);
            if (actual_sum_p[j] !== sum_p_expected[j]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s - sum_p[%0d] mismatch: expected 0x%02h, got 0x%02h",
                       description, j, sum_p_expected[j], actual_sum_p[j]); end
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario: sum_p0_nonzero
        // col[0] = 0x00, col[1]=0x01, col[2]=0x02, col[3]=0x03
        // sum_p[0] = 0x01 ^ 0x02 ^ 0x03 = 0x00? No, 0x01^0x02=0x03, 0x03^0x03=0x00
        // Let's make sum_p[0] nonzero: col[1]=0x10, col[2]=0x20, col[3]=0x30
        // sum_p[0] = 0x10 ^ 0x20 ^ 0x30 = 0x00? 0x10^0x20=0x30, 0x30^0x30=0x00
        // Need: col[1]=0x01, col[2]=0x02, col[3]=0x04 => sum_p[0] = 0x01^0x02^0x04 = 0x07
        test_pattern({8'h00, 8'h01, 8'h02, 8'h04}, "sum_p0_nonzero");

        // Scenario: sum_p0_zero
        // col[0] = anything, col[1]=0x00, col[2]=0x00, col[3]=0x00 => sum_p[0] = 0
        test_pattern({8'hAB, 8'h00, 8'h00, 8'h00}, "sum_p0_zero");

        // Scenario: sum_p3_nonzero
        // col[3] = 0x00, col[0]=0x01, col[1]=0x02, col[2]=0x04 => sum_p[3] = 0x01^0x02^0x04 = 0x07
        test_pattern({8'h01, 8'h02, 8'h04, 8'h00}, "sum_p3_nonzero");

        // Scenario: sum_p3_zero
        // col[3] = anything, col[0]=0x00, col[1]=0x00, col[2]=0x00 => sum_p[3] = 0
        test_pattern({8'h00, 8'h00, 8'h00, 8'hCD}, "sum_p3_zero");

        // Additional corner cases for thoroughness
        // All bytes non-zero, verify all sum_p values
        test_pattern({8'h12, 8'h34, 8'h56, 8'h78}, "all_nonzero");

        // All bytes zero
        test_pattern(32'h00000000, "all_zero");

        // All bytes 0xFF
        test_pattern(32'hFFFFFFFF, "all_ones");

        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENC_MIXCOLUMNS =====
module tb_REQ_ENC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT interface
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;  // unused in this testbench but required for DUT instantiation

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // ------------------------------------------------------------
    // AES GF(2^8) multiplication functions (reference model)
    // ------------------------------------------------------------
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] shifted;
        shifted = a << 1;
        if (a[7])
            gf_mul_02 = shifted ^ 8'h1b;
        else
            gf_mul_02 = shifted;
    endfunction

    function automatic logic [7:0] gf_mul_03(input logic [7:0] a);
        gf_mul_03 = gf_mul_02(a) ^ a;
    endfunction

    // ------------------------------------------------------------
    // Reference model for encryption MixColumns on one column
    // Input: 4 bytes as 32-bit word (big-endian: byte0 is MSB)
    // Output: 4 bytes as 32-bit word
    // ------------------------------------------------------------
    function automatic logic [31:0] ref_mix_columns_enc(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;

        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul_02(s0) ^ gf_mul_03(s1) ^ s2 ^ s3;
        r1 = s0 ^ gf_mul_02(s1) ^ gf_mul_03(s2) ^ s3;
        r2 = s0 ^ s1 ^ gf_mul_02(s2) ^ gf_mul_03(s3);
        r3 = gf_mul_03(s0) ^ s1 ^ s2 ^ gf_mul_02(s3);

        ref_mix_columns_enc = {r0, r1, r2, r3};
    endfunction

    // ------------------------------------------------------------
    // Checker task
    // ------------------------------------------------------------
    task automatic check_enc(input logic [31:0] input_val, input string scenario);
        logic [31:0] expected;
        expected = ref_mix_columns_enc(input_val);
        #1; // small delay for combinational settling
        if (mix_out_enc !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_enc); end
        end
    endtask

    // ------------------------------------------------------------
    // Test stimulus
    // ------------------------------------------------------------
    initial begin
        // Scenario: byte0_input_nonzero
        // Only byte0 (MSB) is non-zero, others zero
        mix_in = 32'h01_00_00_00;
        check_enc(mix_in, "byte0_input_nonzero");

        // Scenario: byte3_input_nonzero
        // Only byte3 (LSB) is non-zero, others zero
        mix_in = 32'h00_00_00_01;
        check_enc(mix_in, "byte3_input_nonzero");

        // Scenario: all_bytes_distinct
        // Use distinct non-zero values for all four bytes
        mix_in = 32'hDB_13_53_45;
        check_enc(mix_in, "all_bytes_distinct");

        // Additional corner cases for thorough coverage
        // All bytes zero
        mix_in = 32'h00_00_00_00;
        check_enc(mix_in, "all_bytes_zero");

        // All bytes maximum (0xFF)
        mix_in = 32'hFF_FF_FF_FF;
        check_enc(mix_in, "all_bytes_0xFF");

        // Alternating bits pattern
        mix_in = 32'hAA_55_AA_55;
        check_enc(mix_in, "alternating_bits");

        // Single bit set in each byte position
        mix_in = 32'h80_00_00_00;
        check_enc(mix_in, "byte0_msb_set");
        mix_in = 32'h00_80_00_00;
        check_enc(mix_in, "byte1_msb_set");
        mix_in = 32'h00_00_80_00;
        check_enc(mix_in, "byte2_msb_set");
        mix_in = 32'h00_00_00_80;
        check_enc(mix_in, "byte3_msb_set");

        // Values that trigger GF multiplication overflow (bit 7 set)
        mix_in = 32'h80_80_80_80;
        check_enc(mix_in, "all_bytes_0x80");

        // Known AES test vector: column from AES-128 state after ShiftRows
        // Example: column [d4, bf, 5d, 30] -> expected [04, 66, 81, e5]
        mix_in = 32'hD4_BF_5D_30;
        check_enc(mix_in, "AES_known_vector_1");

        // Another known vector: [e0, b4, 52, ae] -> [e0, cb, 19, 9a]
        mix_in = 32'hE0_B4_52_AE;
        check_enc(mix_in, "AES_known_vector_2");

        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT interface
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // ------------------------------------------------------------
    // Reference model for AES inverse MixColumns
    // ------------------------------------------------------------
    // Galois Field multiplication by 2 in GF(2^8) with polynomial x^8+x^4+x^3+x+1
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Galois Field multiplication by 4 in GF(2^8)
    function automatic logic [7:0] gf_mul_04(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(a));
    endfunction

    // Helper functions for inverse MixColumns matrix coefficients
    function automatic logic [7:0] mul_0e(input logic [7:0] x);
        logic [7:0] x2, x4, x8;
        x2 = gf_mul_02(x);
        x4 = gf_mul_02(x2);
        x8 = gf_mul_02(x4);
        return x8 ^ x4 ^ x2;
    endfunction

    function automatic logic [7:0] mul_0b(input logic [7:0] x);
        logic [7:0] x2, x4, x8;
        x2 = gf_mul_02(x);
        x4 = gf_mul_02(x2);
        x8 = gf_mul_02(x4);
        return x8 ^ x2 ^ x;
    endfunction

    function automatic logic [7:0] mul_0d(input logic [7:0] x);
        logic [7:0] x2, x4, x8;
        x2 = gf_mul_02(x);
        x4 = gf_mul_02(x2);
        x8 = gf_mul_02(x4);
        return x8 ^ x4 ^ x;
    endfunction

    function automatic logic [7:0] mul_09(input logic [7:0] x);
        logic [7:0] x2, x4, x8;
        x2 = gf_mul_02(x);
        x4 = gf_mul_02(x2);
        x8 = gf_mul_02(x4);
        return x8 ^ x;
    endfunction

    // Reference inverse MixColumns for one column
    function automatic logic [31:0] ref_inv_mix_columns(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        // Inverse MixColumns matrix:
        // [0e, 0b, 0d, 09]
        // [09, 0e, 0b, 0d]
        // [0d, 09, 0e, 0b]
        // [0b, 0d, 09, 0e]
        r0 = mul_0e(s0) ^ mul_0b(s1) ^ mul_0d(s2) ^ mul_09(s3);
        r1 = mul_09(s0) ^ mul_0e(s1) ^ mul_0b(s2) ^ mul_0d(s3);
        r2 = mul_0d(s0) ^ mul_09(s1) ^ mul_0e(s2) ^ mul_0b(s3);
        r3 = mul_0b(s0) ^ mul_0d(s1) ^ mul_09(s2) ^ mul_0e(s3);

        return {r0, r1, r2, r3};
    endfunction

    // ------------------------------------------------------------
    // Checker task
    // ------------------------------------------------------------
    task automatic check_dec(
        input logic [31:0] input_val,
        input string       scenario
    );
        logic [31:0] expected;
        expected = ref_inv_mix_columns(input_val);
        #1; // small delay for combinational settling
        if (mix_out_dec !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_dec); end
        end
    endtask

    // ------------------------------------------------------------
    // Test stimulus
    // ------------------------------------------------------------
    initial begin
        // Wait for initial X propagation to settle
        #10;

        // Scenario: dec_zero_input
        mix_in = 32'h00000000;
        check_dec(mix_in, "dec_zero_input");

        // Scenario: dec_input_nonzero
        mix_in = 32'h01020304;
        check_dec(mix_in, "dec_input_nonzero");

        // Scenario: dec_all_bytes_distinct
        mix_in = 32'h0f1e2d3c;
        check_dec(mix_in, "dec_all_bytes_distinct");

        // Scenario: dec_y0_y1_distinct
        // The internal signals y0 and y1 are derived from XORs of column pairs.
        // To make y0 and y1 distinct, we need col[0]^col[1] != col[2]^col[3]
        // and col[1]^col[2] != col[3]^col[0] (since y0 = aes_mult_04(col[0]^col[1]),
        // y1 = aes_mult_04(col[1]^col[2])). Choose values that satisfy this.
        mix_in = 32'hA5B6C7D8;
        check_dec(mix_in, "dec_y0_y1_distinct");

        // Additional corner: all bytes same non-zero
        mix_in = 32'h55555555;
        check_dec(mix_in, "dec_all_bytes_same_nonzero");

        // Additional corner: max values
        mix_in = 32'hFFFFFFFF;
        check_dec(mix_in, "dec_max_input");

        // Additional corner: single byte non-zero
        mix_in = 32'h0000FF00;
        check_dec(mix_in, "dec_single_byte_nonzero");

        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_GF_MULT_04 u_REQ_GF_MULT_04();
    tb_REQ_ENC_SUM_PARTIAL u_REQ_ENC_SUM_PARTIAL();
    tb_REQ_ENC_MIXCOLUMNS u_REQ_ENC_MIXCOLUMNS();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_GF_MULT_04.__req_done && u_REQ_ENC_SUM_PARTIAL.__req_done && u_REQ_ENC_MIXCOLUMNS.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
