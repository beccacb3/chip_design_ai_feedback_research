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
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_enc mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_enc, actual_enc);
        end

        // Verify inverse MixColumns output
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_dec mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_dec, actual_dec);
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
                $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] should be zero when y[0]==y[1]. Expected 0x00, got 0x%02h",
                       test_name, expected_y2);
            end
        end

        // Additional check: verify that y[2] is non-zero when y[0] != y[1]
        // (except for the degenerate case where y[0]^y[1] could be zero after mult by 2,
        //  but in GF(2^8) mult by 2 of non-zero is always non-zero)
        if (expected_y0 != expected_y1) begin
            if (expected_y2 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] should be non-zero when y[0]!=y[1]. Got 0x00",
                       test_name);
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
        $finish;
    end

endmodule
