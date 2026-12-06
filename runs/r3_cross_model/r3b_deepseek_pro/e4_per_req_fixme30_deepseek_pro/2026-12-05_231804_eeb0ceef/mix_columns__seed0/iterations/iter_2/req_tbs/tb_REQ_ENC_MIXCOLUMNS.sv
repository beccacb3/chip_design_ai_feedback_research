module tb_REQ_ENC_MIXCOLUMNS;

    // DUT interface
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // GF(2^8) multiplication by 2 (x) for expected value computation
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Compute expected encryption MixColumns for a single column.
    // The DUT internally extracts col[0] from mix_in[31:24], col[1] from
    // mix_in[23:16], col[2] from mix_in[15:8], col[3] from mix_in[7:0].
    // The output mix_out_enc[31:24] corresponds to the transformed col[0],
    // mix_out_enc[23:16] to col[1], mix_out_enc[15:8] to col[2],
    // mix_out_enc[7:0] to col[3].
    function automatic logic [31:0] compute_expected_enc(input logic [31:0] col_in);
        logic [7:0] c0, c1, c2, c3;
        logic [7:0] r0, r1, r2, r3;
        logic [7:0] sum_p0, sum_p1, sum_p2, sum_p3;

        // Extract bytes matching DUT internal col[0..3] assignment
        c0 = col_in[31:24];
        c1 = col_in[23:16];
        c2 = col_in[15:8];
        c3 = col_in[7:0];

        // sum_p[j] = XOR of all columns except col[j]
        sum_p0 = c1 ^ c2 ^ c3;
        sum_p1 = c0 ^ c2 ^ c3;
        sum_p2 = c0 ^ c1 ^ c3;
        sum_p3 = c0 ^ c1 ^ c2;

        // r[j] = gf_mul_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j]
        r0 = gf_mul_02(c0 ^ c3) ^ sum_p0;
        r1 = gf_mul_02(c1 ^ c0) ^ sum_p1;
        r2 = gf_mul_02(c2 ^ c1) ^ sum_p2;
        r3 = gf_mul_02(c3 ^ c2) ^ sum_p3;

        return {r0, r1, r2, r3};
    endfunction

    // Check a single test vector
    task automatic check_vector(input logic [31:0] input_val, input string scenario);
        logic [31:0] expected;
        logic [31:0] actual;
        // Apply stimulus
        mix_in = input_val;
        // Allow sufficient time for combinational propagation through
        // the GF(2^8) multiplier chains and XOR trees
        #100;
        expected = compute_expected_enc(input_val);
        actual = mix_out_enc;
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, actual);
        end
    endtask

    // Test procedure
    initial begin
        // Initialize input to a known value before first check
        mix_in = 32'h00000000;
        #100;

        // Scenario: byte0_input_nonzero
        // Only byte 0 (bits [31:24]) is non-zero
        check_vector(32'h01_00_00_00, "byte0_input_nonzero");
        check_vector(32'h7F_00_00_00, "byte0_input_nonzero_alt1");
        check_vector(32'h80_00_00_00, "byte0_input_nonzero_alt2");
        check_vector(32'hFF_00_00_00, "byte0_input_nonzero_alt3");

        // Scenario: byte3_input_nonzero
        // Only byte 3 (bits [7:0]) is non-zero
        check_vector(32'h00_00_00_01, "byte3_input_nonzero");
        check_vector(32'h00_00_00_7F, "byte3_input_nonzero_alt1");
        check_vector(32'h00_00_00_80, "byte3_input_nonzero_alt2");
        check_vector(32'h00_00_00_FF, "byte3_input_nonzero_alt3");

        // Scenario: all_bytes_distinct
        check_vector(32'hDB_13_53_45, "all_bytes_distinct_1");
        check_vector(32'hF2_0A_22_5C, "all_bytes_distinct_2");
        check_vector(32'h01_02_03_04, "all_bytes_distinct_3");
        check_vector(32'hAA_BB_CC_DD, "all_bytes_distinct_4");
        check_vector(32'h00_11_22_33, "all_bytes_distinct_5");

        // Additional corner cases
        // All zeros
        check_vector(32'h00_00_00_00, "all_zeros");
        // All ones
        check_vector(32'hFF_FF_FF_FF, "all_ones");
        // Alternating bits
        check_vector(32'h55_AA_55_AA, "alternating");
        // Single bit set in each byte
        check_vector(32'h80_40_20_10, "single_bits_per_byte");

        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        $finish;
    end

endmodule
