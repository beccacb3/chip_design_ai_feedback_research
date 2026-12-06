`timescale 1ns / 1ps

module tb_mix_columns;

    // DUT ports
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // -------------------------------------------------------------------------
    // Reference model functions for GF(2^8) multiplication
    // -------------------------------------------------------------------------
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    function automatic logic [7:0] gf_mul_03(input logic [7:0] a);
        return gf_mul_02(a) ^ a;
    endfunction

    function automatic logic [7:0] gf_mul_04(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(a));
    endfunction

    function automatic logic [7:0] gf_mul_08(input logic [7:0] a);
        return gf_mul_02(gf_mul_04(a));
    endfunction

    function automatic logic [7:0] gf_mul_09(input logic [7:0] a);
        return gf_mul_08(a) ^ a;
    endfunction

    function automatic logic [7:0] gf_mul_0b(input logic [7:0] a);
        return gf_mul_08(a) ^ gf_mul_02(a) ^ a;
    endfunction

    function automatic logic [7:0] gf_mul_0d(input logic [7:0] a);
        return gf_mul_08(a) ^ gf_mul_04(a) ^ a;
    endfunction

    function automatic logic [7:0] gf_mul_0e(input logic [7:0] a);
        return gf_mul_08(a) ^ gf_mul_04(a) ^ gf_mul_02(a);
    endfunction

    // -------------------------------------------------------------------------
    // Reference MixColumns (encryption)
    // -------------------------------------------------------------------------
    function automatic logic [31:0] ref_mix_enc(input logic [31:0] col_in);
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

        return {r0, r1, r2, r3};
    endfunction

    // -------------------------------------------------------------------------
    // Reference Inverse MixColumns (decryption)
    // -------------------------------------------------------------------------
    function automatic logic [31:0] ref_mix_dec(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul_0e(s0) ^ gf_mul_0b(s1) ^ gf_mul_0d(s2) ^ gf_mul_09(s3);
        r1 = gf_mul_09(s0) ^ gf_mul_0e(s1) ^ gf_mul_0b(s2) ^ gf_mul_0d(s3);
        r2 = gf_mul_0d(s0) ^ gf_mul_09(s1) ^ gf_mul_0e(s2) ^ gf_mul_0b(s3);
        r3 = gf_mul_0b(s0) ^ gf_mul_0d(s1) ^ gf_mul_09(s2) ^ gf_mul_0e(s3);

        return {r0, r1, r2, r3};
    endfunction

    // -------------------------------------------------------------------------
    // Checker task
    // -------------------------------------------------------------------------
    task automatic check_output(
        input logic [31:0] actual_enc,
        input logic [31:0] actual_dec,
        input logic [31:0] expected_enc,
        input logic [31:0] expected_dec,
        input string        test_name
    );
        if (actual_enc !== expected_enc) begin
            $fatal(1, "FAIL: %s - Encryption mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   test_name, mix_in, expected_enc, actual_enc);
        end
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: %s - Decryption mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   test_name, mix_in, expected_dec, actual_dec);
        end
    endtask

    // -------------------------------------------------------------------------
    // Test stimulus
    // -------------------------------------------------------------------------
    initial begin
        logic [31:0] expected_enc, expected_dec;
        logic [31:0] test_vec;
        integer i;

        // Allow some time for DUT to settle
        #10;

        // ---------------------------------------------------------------
        // Test 1: All zeros
        // ---------------------------------------------------------------
        mix_in = 32'h00000000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "All zeros");

        // ---------------------------------------------------------------
        // Test 2: All ones
        // ---------------------------------------------------------------
        mix_in = 32'hFFFFFFFF;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "All ones");

        // ---------------------------------------------------------------
        // Test 3: Single byte patterns (walking 0xFF through bytes)
        // ---------------------------------------------------------------
        mix_in = 32'hFF000000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "Byte0=0xFF");

        mix_in = 32'h00FF0000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "Byte1=0xFF");

        mix_in = 32'h0000FF00;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "Byte2=0xFF");

        mix_in = 32'h000000FF;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "Byte3=0xFF");

        // ---------------------------------------------------------------
        // Test 4: Walking 1s (single bit set in each byte position)
        // ---------------------------------------------------------------
        for (i = 0; i < 32; i++) begin
            mix_in = 32'h00000001 << i;
            #10;
            expected_enc = ref_mix_enc(mix_in);
            expected_dec = ref_mix_dec(mix_in);
            check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec,
                         $sformatf("Walking 1 bit %0d", i));
        end

        // ---------------------------------------------------------------
        // Test 5: Known AES test vectors (FIPS 197)
        // ---------------------------------------------------------------
        // From FIPS 197, Section A.1, after ShiftRows, before MixColumns:
        // State column 0: db, 13, 53, 45 -> after MixColumns: 8e, 4d, a1, bc
        mix_in = 32'hdb135345;
        #10;
        expected_enc = 32'h8e4da1bc;
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "FIPS-197 col0 enc");

        // Verify that applying inverse MixColumns to the encrypted result
        // recovers the original input.
        mix_in = expected_enc;
        #10;
        expected_dec = 32'hdb135345;
        expected_enc = ref_mix_enc(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "FIPS-197 col0 dec recovery");

        // ---------------------------------------------------------------
        // Test 6: Random patterns
        // ---------------------------------------------------------------
        for (i = 0; i < 100; i++) begin
            test_vec = $urandom();
            mix_in = test_vec;
            #10;
            expected_enc = ref_mix_enc(mix_in);
            expected_dec = ref_mix_dec(mix_in);
            check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec,
                         $sformatf("Random test %0d", i));
        end

        // ---------------------------------------------------------------
        // Test 7: Inverse relationship (enc then dec should recover original)
        // ---------------------------------------------------------------
        for (i = 0; i < 20; i++) begin
            test_vec = $urandom();
            mix_in = test_vec;
            #10;
            // Capture encryption output
            expected_enc = mix_out_enc;
            // Now feed encryption output as input
            mix_in = expected_enc;
            #10;
            // Decryption output should equal original test_vec
            if (mix_out_dec !== test_vec) begin
                $fatal(1, "FAIL: Inverse relationship test %0d. Original: 0x%08h, After enc+dec: 0x%08h",
                       i, test_vec, mix_out_dec);
            end
            // Also check that enc output matches reference
            expected_dec = ref_mix_dec(mix_in);
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: Inverse relationship test %0d dec mismatch. Expected: 0x%08h, Got: 0x%08h",
                       i, expected_dec, mix_out_dec);
            end
        end

        // ---------------------------------------------------------------
        // Test 8: Edge cases with MSB set (tests GF multiplication overflow)
        // ---------------------------------------------------------------
        mix_in = 32'h80808080;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "MSB set all bytes");

        mix_in = 32'h80000000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "MSB set byte0 only");

        mix_in = 32'h00800000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "MSB set byte1 only");

        mix_in = 32'h00008000;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "MSB set byte2 only");

        mix_in = 32'h00000080;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "MSB set byte3 only");

        // ---------------------------------------------------------------
        // Test 9: Alternating bit patterns
        // ---------------------------------------------------------------
        mix_in = 32'h55555555;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "0x55 pattern");

        mix_in = 32'hAAAAAAAA;
        #10;
        expected_enc = ref_mix_enc(mix_in);
        expected_dec = ref_mix_dec(mix_in);
        check_output(mix_out_enc, mix_out_dec, expected_enc, expected_dec, "0xAA pattern");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
