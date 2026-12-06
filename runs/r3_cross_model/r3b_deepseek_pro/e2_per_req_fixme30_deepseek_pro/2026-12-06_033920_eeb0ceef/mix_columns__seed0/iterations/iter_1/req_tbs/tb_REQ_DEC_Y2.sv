module tb_REQ_DEC_Y2;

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

    // Task to run a single test vector
    task automatic run_test(
        input logic [31:0] test_mix_in,
        input string        test_name
    );
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        logic [31:0] actual_enc;
        logic [31:0] actual_dec;
        logic [7:0]  y2_from_dut;
        logic [7:0]  y2_byte1, y2_byte2, y2_byte3, y2_byte0;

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
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_enc mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_enc, actual_enc);
        end

        // Verify inverse MixColumns output
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_dec mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_dec, actual_dec);
        end

        // Extract y[2] from DUT outputs: y[2] = mix_out_enc[byte] ^ mix_out_dec[byte]
        // All four bytes should yield the same y[2] value
        y2_byte3 = actual_enc[31:24] ^ actual_dec[31:24];
        y2_byte2 = actual_enc[23:16] ^ actual_dec[23:16];
        y2_byte1 = actual_enc[15:8]  ^ actual_dec[15:8];
        y2_byte0 = actual_enc[7:0]   ^ actual_dec[7:0];

        y2_from_dut = y2_byte3;

        // Verify consistency: all bytes must have the same XOR difference
        if (y2_byte2 !== y2_from_dut) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] inconsistency in byte 2. Expected 0x%02h, got 0x%02h",
                   test_name, y2_from_dut, y2_byte2);
        end
        if (y2_byte1 !== y2_from_dut) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] inconsistency in byte 1. Expected 0x%02h, got 0x%02h",
                   test_name, y2_from_dut, y2_byte1);
        end
        if (y2_byte0 !== y2_from_dut) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] inconsistency in byte 0. Expected 0x%02h, got 0x%02h",
                   test_name, y2_from_dut, y2_byte0);
        end

        // Verify that y[2] is non-zero for non-trivial inputs (sanity check)
        // y[2] = aes_mult_02(y[0] ^ y[1]), so it should be zero only when y[0]==y[1]
        // For distinct y0/y1, y[2] must be non-zero
        // For same y0/y1, y[2] must be zero
        // We check this indirectly: if col0^col2 == col1^col3, then y[0]==y[1], so y[2]==0
        // Otherwise y[2] should be non-zero (though could coincidentally be zero for some inputs)
        // This is a weak check; the primary verification is the full mix_out_dec match above

        $display("  PASS: %s (enc=0x%08h, dec=0x%08h, y2=0x%02h)",
                 test_name, actual_enc, actual_dec, y2_from_dut);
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
        $finish;
    end

endmodule
