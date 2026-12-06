module tb_REQ_ENC_MIXCOLUMNS;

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
            $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_enc);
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
        $finish;
    end

endmodule
