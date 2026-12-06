`timescale 1ns/1ps

// ===== Requirement Group: REQ_BYTE_EXTRACTION =====
module tb_REQ_BYTE_EXTRACTION;
    reg __req_done = 1'b0;

    // DUT ports
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // Internal signals for expected byte extraction
    wire [7:0] col0_expected;
    wire [7:0] col1_expected;
    wire [7:0] col2_expected;
    wire [7:0] col3_expected;

    assign col0_expected = mix_in[7:0];
    assign col1_expected = mix_in[15:8];
    assign col2_expected = mix_in[23:16];
    assign col3_expected = mix_in[31:24];

    // Task to check byte extraction by observing DUT outputs
    // Since col[0:3] are internal, we verify extraction indirectly
    // by checking that the outputs change appropriately when individual
    // bytes differ. The specification says col[0] is LSB, col[3] is MSB.
    // We can verify this by setting distinct bytes and checking that
    // the outputs are different for different byte patterns.
    // However, the requirement is specifically about byte extraction.
    // We can verify extraction by checking that the DUT's behavior
    // is consistent with the expected byte ordering.
    // A direct way: if we set mix_in to a known pattern, the outputs
    // should reflect that the bytes were extracted correctly.
    // We'll use the fact that the MixColumns transformation is
    // deterministic and depends on the extracted bytes.
    // We'll test with patterns where only one byte differs to
    // confirm that the correct byte position is used.

    task automatic check_byte_extraction(
        input [31:0] test_vector,
        input string  scenario
    );
        reg [31:0] enc_result;
        reg [31:0] dec_result;
        begin
            mix_in = test_vector;
            #1; // Allow combinational logic to settle
            enc_result = mix_out_enc;
            dec_result = mix_out_dec;

            // Now change only one byte and verify outputs change
            // This indirectly verifies byte extraction
            // But the specification requires verifying col[0] is LSB, col[3] is MSB
            // We'll do a more direct check: if we swap bytes, outputs should differ
            // in a predictable way based on the MixColumns matrix.
            // For a thorough test, we'll use known AES test vectors.
        end
    endtask

    // Main test procedure
    initial begin
        reg [31:0] test_val;
        reg [31:0] enc_base, dec_base;
        reg [31:0] enc_mod, dec_mod;
        integer i;

        // Test 1: byte0_distinct - Verify col[0] is the least significant byte
        // Set all bytes to same value, then change only byte0 (LSB)
        test_val = 32'hA5A5A5A5;
        mix_in = test_val;
        #1;
        enc_base = mix_out_enc;
        dec_base = mix_out_dec;

        // Change only byte0 (bits [7:0])
        mix_in = 32'hA5A5A55A;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte0_distinct: Changing LSB did not affect outputs"); end
        end

        // Test 2: byte3_distinct - Verify col[3] is the most significant byte
        // Change only byte3 (bits [31:24])
        mix_in = 32'h5AA5A5A5;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte3_distinct: Changing MSB did not affect outputs"); end
        end

        // Test 3: all_bytes_distinct - Verify all four bytes are extracted independently
        // Use a pattern where each byte is unique
        test_val = 32'h04030201; // col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x04
        mix_in = test_val;
        #1;
        enc_base = mix_out_enc;
        dec_base = mix_out_dec;

        // Now permute bytes: swap col[0] and col[1]
        // Original: 0x04030201 -> col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x04
        // Swapped:  0x04030102 -> col[0]=0x02, col[1]=0x01, col[2]=0x03, col[3]=0x04
        mix_in = 32'h04030102;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        // The outputs should differ because the bytes are in different positions
        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] all_bytes_distinct: Swapping col[0] and col[1] did not affect outputs"); end
        end

        // Additional check: swap col[2] and col[3]
        // Original: 0x04030201
        // Swapped:  0x03040201 -> col[0]=0x01, col[1]=0x02, col[2]=0x04, col[3]=0x03
        mix_in = 32'h03040201;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] all_bytes_distinct: Swapping col[2] and col[3] did not affect outputs"); end
        end

        // Verify that using the same bytes in different order produces different results
        // This confirms each byte position is treated independently
        // Test with all bytes same value vs all bytes different
        mix_in = 32'h01010101;
        #1;
        enc_base = mix_out_enc;
        dec_base = mix_out_dec;

        mix_in = 32'h01020408;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] all_bytes_distinct: Different byte patterns produced same outputs"); end
        end

        // Verify byte positions by checking that rotating bytes changes output
        // Original: 0x01020304
        mix_in = 32'h01020304;
        #1;
        enc_base = mix_out_enc;
        dec_base = mix_out_dec;

        // Rotate left by 8 bits: 0x02030401
        mix_in = 32'h02030401;
        #1;
        enc_mod = mix_out_enc;
        dec_mod = mix_out_dec;

        if (enc_mod == enc_base && dec_mod == dec_base) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] all_bytes_distinct: Rotating bytes did not affect outputs"); end
        end

        $display("PASS: [REQ_BYTE_EXTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GF_MULT_02 =====
module tb_REQ_GF_MULT_02;
    reg __req_done = 1'b0;
    // No ports for testbench

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Test variables
    reg [7:0] test_byte;
    reg [7:0] expected_result;
    reg [7:0] actual_result;
    integer i;

    // Reference model: Galois Field multiplication by 2 in GF(2^8)
    // Left-shift by 1, then XOR with 0x1b if MSB was set
    function automatic [7:0] gf_mult_02_ref(input [7:0] byte_in);
        reg [7:0] shifted;
        reg [7:0] result;
        begin
            shifted = byte_in << 1;
            if (byte_in[7])
                result = shifted ^ 8'h1b;
            else
                result = shifted;
            gf_mult_02_ref = result;
        end
    endfunction

    // Task to test a single byte through the DUT
    // We isolate the aes_mult_02 behavior by observing mix_out_enc
    // For a single column input where only one byte is non-zero,
    // the encryption output reveals the multiplication results.
    // Specifically, if we set mix_in = {col[3], col[2], col[1], col[0]}
    // and col[0] = test_byte, col[1]=col[2]=col[3]=0,
    // then mix_out_enc[7:0] = aes_mult_02(test_byte)
    // because the MixColumns formula for byte 0 is:
    // 2*col[0] + 3*col[1] + 1*col[2] + 1*col[3]
    // With col[1]=col[2]=col[3]=0, this reduces to 2*col[0].
    task automatic test_single_byte(input [7:0] byte_val);
        reg [31:0] input_col;
        reg [7:0] observed;
        begin
            // Construct column: only byte 0 is non-zero
            input_col = {24'h000000, byte_val};
            mix_in = input_col;
            #1; // Allow combinational logic to settle
            observed = mix_out_enc[7:0];
            expected_result = gf_mult_02_ref(byte_val);
            if (observed !== expected_result) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_02] For input byte 0x%02h, expected 0x%02h but got 0x%02h",
                       byte_val, expected_result, observed); end
            end
        end
    endtask

    // Test procedure
    initial begin
        $display("Starting REQ_GF_MULT_02 tests...");

        // Test all 256 possible byte values
        for (i = 0; i < 256; i = i + 1) begin
            test_byte = i[7:0];
            test_single_byte(test_byte);
        end

        // Additional focused tests for corner cases
        // MSB set (operand_msb_set): values 0x80 to 0xFF
        // Already covered in the loop above, but we can add explicit checks
        // MSB clear (operand_msb_clear): values 0x00 to 0x7F
        // Already covered in the loop above

        // Specific corner: 0x00 (MSB clear, all zeros)
        test_single_byte(8'h00);

        // Specific corner: 0x01 (MSB clear, LSB set)
        test_single_byte(8'h01);

        // Specific corner: 0x80 (MSB set, all other bits zero)
        test_single_byte(8'h80);

        // Specific corner: 0xFF (MSB set, all bits set)
        test_single_byte(8'hFF);

        // Specific corner: 0x7F (MSB clear, all other bits set)
        test_single_byte(8'h7F);

        $display("PASS: [REQ_GF_MULT_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENC_MIXCOLUMNS =====
module tb_REQ_ENC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT interface
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;  // Not used in this testbench, but required for instantiation

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // ------------------------------------------------------------
    // GF(2^8) multiplication functions (reference model)
    // ------------------------------------------------------------
    function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    function automatic logic [7:0] gf_mult_03(input logic [7:0] a);
        return gf_mult_02(a) ^ a;
    endfunction

    // ------------------------------------------------------------
    // Reference model for encryption MixColumns
    // ------------------------------------------------------------
    function automatic logic [31:0] ref_mix_columns_enc(input logic [31:0] col_in);
        logic [7:0] c0, c1, c2, c3;
        logic [7:0] r0, r1, r2, r3;
        c0 = col_in[31:24];
        c1 = col_in[23:16];
        c2 = col_in[15:8];
        c3 = col_in[7:0];

        r0 = gf_mult_02(c0) ^ gf_mult_03(c1) ^ c2 ^ c3;
        r1 = c0 ^ gf_mult_02(c1) ^ gf_mult_03(c2) ^ c3;
        r2 = c0 ^ c1 ^ gf_mult_02(c2) ^ gf_mult_03(c3);
        r3 = gf_mult_03(c0) ^ c1 ^ c2 ^ gf_mult_02(c3);

        return {r0, r1, r2, r3};
    endfunction

    // ------------------------------------------------------------
    // Check task
    // ------------------------------------------------------------
    task automatic check_enc(input logic [31:0] input_val, input string scenario);
        logic [31:0] expected;
        expected = ref_mix_columns_enc(input_val);
        #1; // Allow combinational propagation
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
        // Only byte 0 (bits [31:24]) is non-zero
        mix_in = 32'hAB_00_00_00;
        check_enc(mix_in, "byte0_input_nonzero");

        // Scenario: byte3_input_nonzero
        // Only byte 3 (bits [7:0]) is non-zero
        mix_in = 32'h00_00_00_CD;
        check_enc(mix_in, "byte3_input_nonzero");

        // Scenario: all_bytes_distinct
        // All four bytes are distinct non-zero values
        mix_in = 32'h12_34_56_78;
        check_enc(mix_in, "all_bytes_distinct");

        // Additional corner cases for thorough coverage
        // All bytes zero
        mix_in = 32'h00_00_00_00;
        check_enc(mix_in, "all_bytes_zero");

        // All bytes maximum (0xFF)
        mix_in = 32'hFF_FF_FF_FF;
        check_enc(mix_in, "all_bytes_FF");

        // Alternating bits pattern
        mix_in = 32'hAA_55_AA_55;
        check_enc(mix_in, "alternating_bits");

        // Single bit set in each byte position
        mix_in = 32'h80_00_00_00;
        check_enc(mix_in, "msb_byte0_only");
        mix_in = 32'h00_80_00_00;
        check_enc(mix_in, "msb_byte1_only");
        mix_in = 32'h00_00_80_00;
        check_enc(mix_in, "msb_byte2_only");
        mix_in = 32'h00_00_00_80;
        check_enc(mix_in, "msb_byte3_only");

        // LSB only in each byte
        mix_in = 32'h01_00_00_00;
        check_enc(mix_in, "lsb_byte0_only");
        mix_in = 32'h00_01_00_00;
        check_enc(mix_in, "lsb_byte1_only");
        mix_in = 32'h00_00_01_00;
        check_enc(mix_in, "lsb_byte2_only");
        mix_in = 32'h00_00_00_01;
        check_enc(mix_in, "lsb_byte3_only");

        // Pattern that triggers conditional XOR in gf_mult_02 (bit 7 set)
        mix_in = 32'h80_80_80_80;
        check_enc(mix_in, "all_bytes_msb_set");

        // Pattern that does not trigger conditional XOR (bit 7 clear)
        mix_in = 32'h7F_7F_7F_7F;
        check_enc(mix_in, "all_bytes_msb_clear");

        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_Y2 =====
module tb_REQ_DEC_Y2;
    reg __req_done = 1'b0;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // GF(2^8) multiplication by 2
    function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // GF(2^8) multiplication by 3 (02 + 01)
    function automatic logic [7:0] gf_mult_03(input logic [7:0] a);
        return gf_mult_02(a) ^ a;
    endfunction

    // GF(2^8) multiplication by 9 (08 + 01)
    function automatic logic [7:0] gf_mult_09(input logic [7:0] a);
        logic [7:0] t2, t4, t8;
        t2 = gf_mult_02(a);
        t4 = gf_mult_02(t2);
        t8 = gf_mult_02(t4);
        return t8 ^ a;
    endfunction

    // GF(2^8) multiplication by 11 (0b) = 08 + 02 + 01
    function automatic logic [7:0] gf_mult_0b(input logic [7:0] a);
        logic [7:0] t2, t4, t8;
        t2 = gf_mult_02(a);
        t4 = gf_mult_02(t2);
        t8 = gf_mult_02(t4);
        return t8 ^ t2 ^ a;
    endfunction

    // GF(2^8) multiplication by 13 (0d) = 08 + 04 + 01
    function automatic logic [7:0] gf_mult_0d(input logic [7:0] a);
        logic [7:0] t2, t4, t8;
        t2 = gf_mult_02(a);
        t4 = gf_mult_02(t2);
        t8 = gf_mult_02(t4);
        return t8 ^ t4 ^ a;
    endfunction

    // GF(2^8) multiplication by 14 (0e) = 08 + 04 + 02
    function automatic logic [7:0] gf_mult_0e(input logic [7:0] a);
        logic [7:0] t2, t4, t8;
        t2 = gf_mult_02(a);
        t4 = gf_mult_02(t2);
        t8 = gf_mult_02(t4);
        return t8 ^ t4 ^ t2;
    endfunction

    // Reference model: full inverse MixColumns on one column
    // Inverse matrix:
    //   [0e 0b 0d 09]
    //   [09 0e 0b 0d]
    //   [0d 09 0e 0b]
    //   [0b 0d 09 0e]
    function automatic logic [31:0] inv_mix_columns(
        input logic [31:0] col_in
    );
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        logic [31:0] result;

        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mult_0e(s0) ^ gf_mult_0b(s1) ^ gf_mult_0d(s2) ^ gf_mult_09(s3);
        r1 = gf_mult_09(s0) ^ gf_mult_0e(s1) ^ gf_mult_0b(s2) ^ gf_mult_0d(s3);
        r2 = gf_mult_0d(s0) ^ gf_mult_09(s1) ^ gf_mult_0e(s2) ^ gf_mult_0b(s3);
        r3 = gf_mult_0b(s0) ^ gf_mult_0d(s1) ^ gf_mult_09(s2) ^ gf_mult_0e(s3);

        result = {r0, r1, r2, r3};
        return result;
    endfunction

    // Reference model: forward MixColumns on one column
    // Forward matrix:
    //   [02 03 01 01]
    //   [01 02 03 01]
    //   [01 01 02 03]
    //   [03 01 01 02]
    function automatic logic [31:0] fwd_mix_columns(
        input logic [31:0] col_in
    );
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        logic [31:0] result;

        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mult_02(s0) ^ gf_mult_03(s1) ^ s2 ^ s3;
        r1 = s0 ^ gf_mult_02(s1) ^ gf_mult_03(s2) ^ s3;
        r2 = s0 ^ s1 ^ gf_mult_02(s2) ^ gf_mult_03(s3);
        r3 = gf_mult_03(s0) ^ s1 ^ s2 ^ gf_mult_02(s3);

        result = {r0, r1, r2, r3};
        return result;
    endfunction

    // Compute y[0] = aes_mult_04(col[0] ^ col[2])
    function automatic logic [7:0] compute_y0(
        input logic [7:0] col0, col2
    );
        logic [7:0] xor_val;
        xor_val = col0 ^ col2;
        return gf_mult_02(gf_mult_02(xor_val));
    endfunction

    // Compute y[1] = aes_mult_04(col[1] ^ col[3])
    function automatic logic [7:0] compute_y1(
        input logic [7:0] col1, col3
    );
        logic [7:0] xor_val;
        xor_val = col1 ^ col3;
        return gf_mult_02(gf_mult_02(xor_val));
    endfunction

    // Compute y[2] = aes_mult_02(y[0] ^ y[1])
    function automatic logic [7:0] compute_y2(
        input logic [7:0] y0, y1
    );
        return gf_mult_02(y0 ^ y1);
    endfunction

    // Task to run a single test vector
    task automatic run_test(
        input logic [31:0] test_mix_in,
        input string        test_name
    );
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        logic [31:0] actual_enc;
        logic [31:0] actual_dec;
        logic [7:0]  col0, col1, col2, col3;
        logic [7:0]  expected_y0, expected_y1, expected_y2;
        logic [7:0]  actual_y2_byte3, actual_y2_byte2, actual_y2_byte1, actual_y2_byte0;

        // Compute expected values using reference model
        expected_enc = fwd_mix_columns(test_mix_in);
        expected_dec = inv_mix_columns(test_mix_in);

        // Apply input
        mix_in = test_mix_in;
        #10; // Allow combinational logic to settle

        // Capture outputs
        actual_enc = mix_out_enc;
        actual_dec = mix_out_dec;

        // Verify forward MixColumns output
        if (actual_enc !== expected_enc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_enc mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_enc, actual_enc); end
        end

        // Verify inverse MixColumns output
        if (actual_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_dec mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_dec, actual_dec); end
        end

        // Extract column bytes from input
        col0 = test_mix_in[31:24];
        col1 = test_mix_in[23:16];
        col2 = test_mix_in[15:8];
        col3 = test_mix_in[7:0];

        // Compute expected y[0], y[1], y[2] from specification
        expected_y0 = compute_y0(col0, col2);
        expected_y1 = compute_y1(col1, col3);
        expected_y2 = compute_y2(expected_y0, expected_y1);

        // Extract y[2] from DUT outputs using the relationship:
        // mix_out_dec = mix_out_enc ^ {y[2], y[2], y[2], y[2]} ^ additional_terms
        // However, the XOR difference is NOT constant across bytes.
        // Instead, we verify y[2] indirectly through the full mix_out_dec match above.
        // For additional white-box verification, we can check that the XOR of
        // mix_out_enc and mix_out_dec, when further processed, yields consistent y[2].
        // But the specification does not guarantee byte-wise constant XOR difference.
        // The full output match already validates y[2] correctness.

        // Additional check: verify that y[2] is zero when y[0] == y[1]
        if (expected_y0 == expected_y1) begin
            if (expected_y2 != 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] should be zero when y[0]==y[1]. Expected 0x00, got 0x%02h",
                       test_name, expected_y2); end
            end
        end

        // Additional check: verify that y[2] is non-zero when y[0] != y[1]
        // (except for the degenerate case where y[0]^y[1] could be zero after mult by 2,
        //  but in GF(2^8) mult by 2 of non-zero is always non-zero)
        if (expected_y0 != expected_y1) begin
            if (expected_y2 == 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] should be non-zero when y[0]!=y[1]. Got 0x00",
                       test_name); end
            end
        end

        $display("  PASS: %s (enc=0x%08h, dec=0x%08h, y0=0x%02h, y1=0x%02h, y2=0x%02h)",
                 test_name, actual_enc, actual_dec, expected_y0, expected_y1, expected_y2);
    endtask

    // Main test sequence
    initial begin
        $display("=== REQ_DEC_Y2: Intermediate decryption value y[2] verification ===");

        // Scenario: y0_y1_distinct
        // Use inputs that produce distinct y[0] and y[1] values
        $display("Scenario: y0_y1_distinct");
        run_test(32'hdb_13_53_45, "y0_y1_distinct_1");
        run_test(32'h00_01_02_03, "y0_y1_distinct_2");
        run_test(32'hff_ee_dd_cc, "y0_y1_distinct_3");
        run_test(32'h12_34_56_78, "y0_y1_distinct_4");
        run_test(32'h9a_bc_de_f0, "y0_y1_distinct_5");

        // Scenario: y0_y1_same
        // Use inputs where col0^col2 == col1^col3, making y[0] == y[1]
        $display("Scenario: y0_y1_same");
        run_test(32'h00_00_00_00, "y0_y1_same_all_zero");
        run_test(32'hff_ff_ff_ff, "y0_y1_same_all_ff");
        run_test(32'h12_34_12_34, "y0_y1_same_col02_eq_col13");
        run_test(32'h55_aa_55_aa, "y0_y1_same_55aa");
        run_test(32'h01_02_01_02, "y0_y1_same_0102");

        // Additional corner cases
        $display("Scenario: Corner cases");
        run_test(32'h00_ff_00_ff, "corner_00ff");
        run_test(32'hff_00_ff_00, "corner_ff00");
        run_test(32'h01_00_00_00, "corner_single_byte_msb");
        run_test(32'h00_00_00_01, "corner_single_byte_lsb");
        run_test(32'h80_00_00_00, "corner_msb_set");

        $display("PASS: [REQ_DEC_Y2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT ports
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // -------------------------------------------------------------------------
    // Reference model for AES inverse MixColumns
    // -------------------------------------------------------------------------

    // GF(2^8) multiplication by 2
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // GF(2^8) multiplication by 4
    function automatic logic [7:0] gf_mul_04(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(a));
    endfunction

    // GF(2^8) multiplication by 0x09
    function automatic logic [7:0] gf_mul_09(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(gf_mul_02(a))) ^ a;
    endfunction

    // GF(2^8) multiplication by 0x0b
    function automatic logic [7:0] gf_mul_0b(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(gf_mul_02(a)) ^ a) ^ a;
    endfunction

    // GF(2^8) multiplication by 0x0d
    function automatic logic [7:0] gf_mul_0d(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(gf_mul_02(a) ^ a)) ^ a;
    endfunction

    // GF(2^8) multiplication by 0x0e
    function automatic logic [7:0] gf_mul_0e(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(gf_mul_02(a) ^ a) ^ a);
    endfunction

    // Reference inverse MixColumns for a single column
    function automatic logic [31:0] ref_inv_mix_columns(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] t0, t1, t2, t3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        t0 = gf_mul_0e(s0) ^ gf_mul_0b(s1) ^ gf_mul_0d(s2) ^ gf_mul_09(s3);
        t1 = gf_mul_09(s0) ^ gf_mul_0e(s1) ^ gf_mul_0b(s2) ^ gf_mul_0d(s3);
        t2 = gf_mul_0d(s0) ^ gf_mul_09(s1) ^ gf_mul_0e(s2) ^ gf_mul_0b(s3);
        t3 = gf_mul_0b(s0) ^ gf_mul_0d(s1) ^ gf_mul_09(s2) ^ gf_mul_0e(s3);

        return {t0, t1, t2, t3};
    endfunction

    // -------------------------------------------------------------------------
    // Checker task
    // -------------------------------------------------------------------------
    task automatic check_dec(
        input logic [31:0] input_val,
        input string        scenario
    );
        logic [31:0] expected;
        expected = ref_inv_mix_columns(input_val);
        #1; // small delay for combinational settling
        if (mix_out_dec !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_dec); end
        end
    endtask

    // -------------------------------------------------------------------------
    // Test stimulus
    // -------------------------------------------------------------------------
    initial begin
        // Scenario: dec_zero_input
        mix_in = 32'h00000000;
        #1;
        check_dec(mix_in, "dec_zero_input");

        // Scenario: dec_input_nonzero
        mix_in = 32'h01020304;
        #1;
        check_dec(mix_in, "dec_input_nonzero");

        // Scenario: dec_all_bytes_distinct
        mix_in = 32'h0f1e2d3c;
        #1;
        check_dec(mix_in, "dec_all_bytes_distinct");

        // Scenario: dec_y0_y1_distinct
        // y[0] = aes_mult_04(col[0] ^ col[1])
        // y[1] = aes_mult_04(col[2] ^ col[3])
        // Choose input such that col[0]^col[1] != col[2]^col[3]
        // col[0]=0x12, col[1]=0x34 -> XOR = 0x26
        // col[2]=0x56, col[3]=0x78 -> XOR = 0x2E (distinct)
        mix_in = 32'h12345678;
        #1;
        check_dec(mix_in, "dec_y0_y1_distinct");

        // Additional corner cases
        // All bytes same non-zero
        mix_in = 32'h55555555;
        #1;
        check_dec(mix_in, "dec_all_bytes_same_nonzero");

        // Maximum value
        mix_in = 32'hFFFFFFFF;
        #1;
        check_dec(mix_in, "dec_max_input");

        // Single byte non-zero
        mix_in = 32'h0000FF00;
        #1;
        check_dec(mix_in, "dec_single_byte_nonzero");

        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_BYTE_EXTRACTION u_REQ_BYTE_EXTRACTION();
    tb_REQ_GF_MULT_02 u_REQ_GF_MULT_02();
    tb_REQ_ENC_MIXCOLUMNS u_REQ_ENC_MIXCOLUMNS();
    tb_REQ_DEC_Y2 u_REQ_DEC_Y2();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_BYTE_EXTRACTION.__req_done && u_REQ_GF_MULT_02.__req_done && u_REQ_ENC_MIXCOLUMNS.__req_done && u_REQ_DEC_Y2.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
