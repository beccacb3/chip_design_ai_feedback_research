`timescale 1ns/1ps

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

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_ENC_SUM_PARTIAL u_REQ_ENC_SUM_PARTIAL();
    tb_REQ_ENC_MIXCOLUMNS u_REQ_ENC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_ENC_SUM_PARTIAL.__req_done && u_REQ_ENC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
