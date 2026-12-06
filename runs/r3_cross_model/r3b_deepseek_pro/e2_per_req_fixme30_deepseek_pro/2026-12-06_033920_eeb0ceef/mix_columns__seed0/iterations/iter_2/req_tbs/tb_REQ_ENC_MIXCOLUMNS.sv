module tb_REQ_ENC_MIXCOLUMNS;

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
            $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: input=0x%08h, expected=0x%08h, got=0x%08h",
                   scenario, input_val, expected, mix_out_enc);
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
        $finish;
    end

endmodule
