module tb_REQ_DEC_MIXCOLUMNS;

    // DUT signals
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // ------------------------------------------------------------
    // Reference model for AES MixColumns and Inverse MixColumns
    // ------------------------------------------------------------

    // GF(2^8) multiplication by 2
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // GF(2^8) multiplication by 4 (using mul_02 twice)
    function automatic logic [7:0] gf_mul_04(input logic [7:0] a);
        return gf_mul_02(gf_mul_02(a));
    endfunction

    // Reference encryption MixColumns on a single column
    function automatic logic [31:0] ref_mix_enc(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul_02(s0) ^ gf_mul_02(s1) ^ s1 ^ s2 ^ s3;
        r1 = s0 ^ gf_mul_02(s1) ^ gf_mul_02(s2) ^ s2 ^ s3;
        r2 = s0 ^ s1 ^ gf_mul_02(s2) ^ gf_mul_02(s3) ^ s3;
        r3 = gf_mul_02(s0) ^ s0 ^ s1 ^ s2 ^ gf_mul_02(s3);

        return {r0, r1, r2, r3};
    endfunction

    // Reference decryption (inverse) MixColumns on a single column
    function automatic logic [31:0] ref_mix_dec(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul_04(s0) ^ gf_mul_02(s0) ^ gf_mul_04(s1) ^ gf_mul_02(s1) ^
             gf_mul_04(s2) ^ gf_mul_02(s2) ^ gf_mul_04(s3) ^ gf_mul_02(s3);
        // Simplified: r0 = 0x0e*s0 ^ 0x0b*s1 ^ 0x0d*s2 ^ 0x09*s3
        // Using the standard inverse matrix coefficients:
        // 0e=14, 0b=11, 0d=13, 09=9
        r0 = gf_mul_02(gf_mul_02(gf_mul_02(s0) ^ s0) ^ s0) ^   // 0e*s0
             gf_mul_02(gf_mul_02(gf_mul_02(s1) ^ s1) ^ s1) ^ s1 ^ // 0b*s1
             gf_mul_02(gf_mul_02(gf_mul_02(s2) ^ s2) ^ s2) ^ s2 ^ // 0d*s2
             gf_mul_02(gf_mul_02(gf_mul_02(s3))) ^ s3;            // 09*s3

        r1 = gf_mul_02(gf_mul_02(gf_mul_02(s0))) ^ s0 ^            // 09*s0
             gf_mul_02(gf_mul_02(gf_mul_02(s1) ^ s1) ^ s1) ^       // 0e*s1
             gf_mul_02(gf_mul_02(gf_mul_02(s2) ^ s2) ^ s2) ^ s2 ^ // 0b*s2
             gf_mul_02(gf_mul_02(gf_mul_02(s3) ^ s3) ^ s3) ^ s3;  // 0d*s3

        r2 = gf_mul_02(gf_mul_02(gf_mul_02(s0) ^ s0) ^ s0) ^ s0 ^ // 0d*s0
             gf_mul_02(gf_mul_02(gf_mul_02(s1))) ^ s1 ^            // 09*s1
             gf_mul_02(gf_mul_02(gf_mul_02(s2) ^ s2) ^ s2) ^       // 0e*s2
             gf_mul_02(gf_mul_02(gf_mul_02(s3) ^ s3) ^ s3) ^ s3;  // 0b*s3

        r3 = gf_mul_02(gf_mul_02(gf_mul_02(s0) ^ s0) ^ s0) ^ s0 ^ // 0b*s0
             gf_mul_02(gf_mul_02(gf_mul_02(s1) ^ s1) ^ s1) ^ s1 ^ // 0d*s1
             gf_mul_02(gf_mul_02(gf_mul_02(s2))) ^ s2 ^            // 09*s2
             gf_mul_02(gf_mul_02(gf_mul_02(s3) ^ s3) ^ s3);        // 0e*s3

        return {r0, r1, r2, r3};
    endfunction

    // ------------------------------------------------------------
    // Checker task
    // ------------------------------------------------------------
    task automatic check_dec(
        input string        scenario,
        input logic [31:0]  input_val,
        input logic [31:0]  expected_dec
    );
        logic [31:0] actual_dec;
        #1; // small delay to allow combinational logic to settle
        actual_dec = mix_out_dec;
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Scenario '%s': input=0x%08h, expected dec=0x%08h, got dec=0x%08h",
                   scenario, input_val, expected_dec, actual_dec);
        end
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Test 1: dec_zero_input
        mix_in = 32'h00000000;
        check_dec("dec_zero_input", mix_in, ref_mix_dec(mix_in));

        // Test 2: dec_input_nonzero (single non-zero byte)
        mix_in = 32'h01000000;
        check_dec("dec_input_nonzero_byte0", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h0000FF00;
        check_dec("dec_input_nonzero_byte2", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h000000AB;
        check_dec("dec_input_nonzero_byte3", mix_in, ref_mix_dec(mix_in));

        // Test 3: dec_all_bytes_distinct
        mix_in = 32'h01020304;
        check_dec("dec_all_bytes_distinct", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'hFFEEDDCC;
        check_dec("dec_all_bytes_distinct_2", mix_in, ref_mix_dec(mix_in));

        // Test 4: dec_y0_y1_distinct
        // The internal signals y0 and y1 are derived from col pairs.
        // y0 = aes_mult_04(col[0] ^ col[2])
        // y1 = aes_mult_04(col[1] ^ col[3])
        // To make y0 != y1, ensure col[0]^col[2] != col[1]^col[3]
        mix_in = 32'hAABBCCDD; // col0=AA, col1=BB, col2=CC, col3=DD
        // AA^CC = 0x66, BB^DD = 0x66 -> y0 == y1 (not distinct)
        // Choose values to make them distinct:
        mix_in = 32'h10203040; // col0=10, col1=20, col2=30, col3=40
        // 10^30=20, 20^40=60 -> distinct
        check_dec("dec_y0_y1_distinct", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h0F1E2D3C;
        check_dec("dec_y0_y1_distinct_2", mix_in, ref_mix_dec(mix_in));

        // Additional corner: all bytes same non-zero
        mix_in = 32'h55555555;
        check_dec("dec_all_same_nonzero", mix_in, ref_mix_dec(mix_in));

        // Additional corner: maximum values
        mix_in = 32'hFFFFFFFF;
        check_dec("dec_all_ones", mix_in, ref_mix_dec(mix_in));

        // Additional corner: alternating pattern
        mix_in = 32'hAA55AA55;
        check_dec("dec_alternating", mix_in, ref_mix_dec(mix_in));

        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end

endmodule
