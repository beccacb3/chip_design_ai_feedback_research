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

    // Reference model functions for GF(2^8) multiplication
    function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    function automatic logic [7:0] gf_mult_04(input logic [7:0] a);
        return gf_mult_02(gf_mult_02(a));
    endfunction

    // Reference model for y[0], y[1], y[2] computation
    // y[0] = aes_mult_04(col[0] ^ col[2])
    // y[1] = aes_mult_04(col[1] ^ col[3])
    // y[2] = aes_mult_02(y[0] ^ y[1])
    function automatic logic [7:0] compute_y2(
        input logic [7:0] col0, col1, col2, col3
    );
        logic [7:0] y0, y1;
        y0 = gf_mult_04(col0 ^ col2);
        y1 = gf_mult_04(col1 ^ col3);
        return gf_mult_02(y0 ^ y1);
    endfunction

    // Reference model for mix_out_dec byte extraction
    // mix_out_dec[31:24] = mix_out_enc[31:24] ^ y[2]
    // mix_out_dec[23:16] = mix_out_enc[23:16] ^ y[2]
    // mix_out_dec[15:8]  = mix_out_enc[15:8]  ^ y[2]
    // mix_out_dec[7:0]   = mix_out_enc[7:0]   ^ y[2]
    function automatic logic [31:0] compute_mix_out_dec(
        input logic [31:0] enc_out,
        input logic [7:0]  y2
    );
        logic [31:0] result;
        result[31:24] = enc_out[31:24] ^ y2;
        result[23:16] = enc_out[23:16] ^ y2;
        result[15:8]  = enc_out[15:8]  ^ y2;
        result[7:0]   = enc_out[7:0]   ^ y2;
        return result;
    endfunction

    // Task to run a single test vector
    task automatic run_test(
        input logic [31:0] test_mix_in,
        input string        test_name
    );
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] expected_y2;
        logic [31:0] expected_dec;
        logic [7:0] actual_y2;
        logic [31:0] actual_enc;
        logic [31:0] actual_dec;

        // Apply input
        mix_in = test_mix_in;
        #10; // Allow combinational logic to settle

        // Capture outputs
        actual_enc = mix_out_enc;
        actual_dec = mix_out_dec;

        // Extract columns from input
        col0 = test_mix_in[31:24];
        col1 = test_mix_in[23:16];
        col2 = test_mix_in[15:8];
        col3 = test_mix_in[7:0];

        // Compute expected y[2]
        expected_y2 = compute_y2(col0, col1, col2, col3);

        // Compute expected mix_out_dec
        expected_dec = compute_mix_out_dec(actual_enc, expected_y2);

        // Extract actual y[2] from DUT outputs
        // y[2] = mix_out_enc[31:24] ^ mix_out_dec[31:24]
        // (All bytes should have the same XOR difference)
        actual_y2 = actual_enc[31:24] ^ actual_dec[31:24];

        // Verify y[2] value
        if (actual_y2 !== expected_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: y[2] mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, expected_y2, actual_y2);
        end

        // Verify that all four bytes of mix_out_dec have the same y[2] XOR
        if ((actual_enc[23:16] ^ actual_dec[23:16]) !== actual_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: Byte 2 y[2] inconsistency. Expected 0x%02h, got 0x%02h",
                   test_name, actual_y2, actual_enc[23:16] ^ actual_dec[23:16]);
        end
        if ((actual_enc[15:8] ^ actual_dec[15:8]) !== actual_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: Byte 1 y[2] inconsistency. Expected 0x%02h, got 0x%02h",
                   test_name, actual_y2, actual_enc[15:8] ^ actual_dec[15:8]);
        end
        if ((actual_enc[7:0] ^ actual_dec[7:0]) !== actual_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: Byte 0 y[2] inconsistency. Expected 0x%02h, got 0x%02h",
                   test_name, actual_y2, actual_enc[7:0] ^ actual_dec[7:0]);
        end

        // Verify full mix_out_dec matches expected
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s: mix_out_dec mismatch. Expected 0x%08h, got 0x%08h",
                   test_name, expected_dec, actual_dec);
        end

        $display("  PASS: %s (y2=0x%02h)", test_name, actual_y2);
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
