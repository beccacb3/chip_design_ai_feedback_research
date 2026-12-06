module tb_REQ_DEC_MIXCOLUMNS;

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

    // Reference inverse MixColumns for a single column
    function automatic logic [31:0] ref_inv_mix_columns(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] t0, t1, t2, t3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        // Inverse MixColumns matrix:
        // [0e 0b 0d 09]
        // [09 0e 0b 0d]
        // [0d 09 0e 0b]
        // [0b 0d 09 0e]
        // Multiplication by 0e = mul_02(mul_02(mul_02(a) ^ a) ^ a)
        // Multiplication by 0b = mul_02(mul_02(mul_02(a) ^ a)) ^ a
        // Multiplication by 0d = mul_02(mul_02(mul_02(a) ^ a)) ^ a
        // Multiplication by 09 = mul_02(mul_02(mul_02(a))) ^ a
        // We implement these using gf_mul_02 and gf_mul_04 for clarity.

        function automatic logic [7:0] gf_mul_09(input logic [7:0] a);
            return gf_mul_02(gf_mul_02(gf_mul_02(a))) ^ a;
        endfunction

        function automatic logic [7:0] gf_mul_0b(input logic [7:0] a);
            return gf_mul_02(gf_mul_02(gf_mul_02(a)) ^ a) ^ a;
        endfunction

        function automatic logic [7:0] gf_mul_0d(input logic [7:0] a);
            return gf_mul_02(gf_mul_02(gf_mul_02(a) ^ a)) ^ a;
        endfunction

        function automatic logic [7:0] gf_mul_0e(input logic [7:0] a);
            return gf_mul_02(gf_mul_02(gf_mul_02(a) ^ a) ^ a);
        endfunction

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
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_dec);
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
        // The internal signals y[0] and y[1] are derived from XORs of column pairs.
        // To ensure they are distinct, we choose an input where col[0]^col[1] != col[2]^col[3].
        // Example: col[0]=0xAA, col[1]=0xBB, col[2]=0xCC, col[3]=0xDD
        // col[0]^col[1] = 0x11, col[2]^col[3] = 0x11 -> not distinct.
        // Choose: col[0]=0x12, col[1]=0x34, col[2]=0x56, col[3]=0x78
        // col[0]^col[1] = 0x26, col[2]^col[3] = 0x2E -> distinct.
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
        $finish;
    end

endmodule
