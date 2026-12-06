module tb_REQ_DEC_MIXCOLUMNS;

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
        // Multiplication by 0e = mul_02(mul_02(mul_02(x))) ^ mul_02(mul_02(x)) ^ mul_02(x)
        // Multiplication by 0b = mul_02(mul_02(mul_02(x))) ^ mul_02(x) ^ x
        // Multiplication by 0d = mul_02(mul_02(mul_02(x))) ^ mul_02(mul_02(x)) ^ x
        // Multiplication by 09 = mul_02(mul_02(mul_02(x))) ^ x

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
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_dec);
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
        $finish;
    end

endmodule
