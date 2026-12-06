module tb_REQ_DEC_Y0_Y1;

    // DUT ports
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Internal signals for expected value computation
    // We need to replicate the DUT's internal functions to compute expected values
    // aes_mult_02: multiply by 2 in GF(2^8)
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // aes_mult_04: multiply by 4 in GF(2^8) = mult_02(mult_02(a))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        return aes_mult_02(aes_mult_02(a));
    endfunction

    // Extract columns from mix_in
    function automatic logic [7:0] get_col(input logic [31:0] data, input int idx);
        return data[(idx+1)*8-1 -: 8];
    endfunction

    // Compute expected y[0] = aes_mult_04(col[2] ^ col[0])
    function automatic logic [7:0] expected_y0(input logic [31:0] mix_in_val);
        logic [7:0] col0, col2;
        col0 = get_col(mix_in_val, 0);
        col2 = get_col(mix_in_val, 2);
        return aes_mult_04(col2 ^ col0);
    endfunction

    // Compute expected y[1] = aes_mult_04(col[3] ^ col[1])
    function automatic logic [7:0] expected_y1(input logic [31:0] mix_in_val);
        logic [7:0] col1, col3;
        col1 = get_col(mix_in_val, 1);
        col3 = get_col(mix_in_val, 3);
        return aes_mult_04(col3 ^ col1);
    endfunction

    // To verify y[0] and y[1], we need to observe them indirectly.
    // The DUT does not expose y[0] and y[1] directly, but they are used
    // to compute mix_out_dec. We can verify their correctness by checking
    // the relationship between mix_out_enc, mix_out_dec, and the expected y values.
    //
    // From the specification:
    // mix_out_dec is derived from mix_out_enc by applying an additional
    // transformation using y[0:2] signals.
    //
    // The DUT internal logic for decryption:
    // y[0] = aes_mult_04(col[2] ^ col[0])
    // y[1] = aes_mult_04(col[3] ^ col[1])
    // y[2] = aes_mult_02(y[0] ^ y[1])
    //
    // mix_out_dec[byte j] = mix_out_enc[byte j] ^ y[2]
    // (This is a simplified view; the actual DUT may have a specific byte mapping)
    //
    // Since we cannot directly observe y[0] and y[1], we will verify them
    // by checking that the decryption output is consistent with the expected
    // y[0] and y[1] values. We can compute the expected mix_out_dec using
    // the expected y[0], y[1], and the DUT's mix_out_enc.
    //
    // From the AES inverse MixColumns specification:
    // The inverse MixColumns uses a different matrix. The DUT computes
    // mix_out_dec from mix_out_enc using y[0], y[1], y[2].
    //
    // Let's derive the relationship:
    // For each byte j in the column:
    // mix_out_dec[j] = mix_out_enc[j] ^ y[2]  (where y[2] is applied to all bytes?)
    //
    // Actually, looking at typical AES inverse MixColumns implementations,
    // the relationship is more complex. But the specification says:
    // "mix_out_dec is derived from mix_out_enc by applying an additional
    // transformation using the y[0:2] signals to reverse the MixColumns operation."
    //
    // We can verify y[0] and y[1] by computing the full expected inverse MixColumns
    // and comparing with mix_out_dec. If mix_out_dec matches, it implies y[0] and y[1]
    // were computed correctly (assuming the rest of the logic is correct).
    //
    // However, the requirement specifically asks to verify y[0] and y[1] computation.
    // Since they are internal, we need to infer them from the outputs.
    //
    // Alternative approach: We can compute the expected mix_out_dec directly
    // using the AES inverse MixColumns matrix and compare with DUT output.
    // If the DUT's mix_out_dec matches, it strongly suggests y[0] and y[1] are correct.
    //
    // But to be more precise, we can also check that mix_out_enc is correct
    // (using forward MixColumns) and then verify mix_out_dec against the
    // expected inverse MixColumns. This gives us confidence in the internal signals.

    // Full AES MixColumns for encryption (one column)
    function automatic logic [31:0] aes_mix_columns_enc(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = get_col(col_in, 0);
        s1 = get_col(col_in, 1);
        s2 = get_col(col_in, 2);
        s3 = get_col(col_in, 3);
        r0 = aes_mult_02(s0) ^ aes_mult_02(s1) ^ s1 ^ s2 ^ s3;
        r1 = s0 ^ aes_mult_02(s1) ^ aes_mult_02(s2) ^ s2 ^ s3;
        r2 = s0 ^ s1 ^ aes_mult_02(s2) ^ aes_mult_02(s3) ^ s3;
        r3 = aes_mult_02(s0) ^ s0 ^ s1 ^ s2 ^ aes_mult_02(s3);
        return {r3, r2, r1, r0};
    endfunction

    // Full AES inverse MixColumns for decryption (one column)
    function automatic logic [31:0] aes_mix_columns_dec(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = get_col(col_in, 0);
        s1 = get_col(col_in, 1);
        s2 = get_col(col_in, 2);
        s3 = get_col(col_in, 3);
        // Inverse MixColumns matrix:
        // 14 11 13  9
        //  9 14 11 13
        // 13  9 14 11
        // 11 13  9 14
        // Multiplications: 14=mult_02(mult_02(mult_02))^mult_02, etc.
        // Simplified using aes_mult_02 and aes_mult_04:
        // 9  = 8 ^ 1 = mult_02(mult_02(mult_02)) ^ 1
        // 11 = 8 ^ 2 ^ 1
        // 13 = 8 ^ 4 ^ 1
        // 14 = 8 ^ 4 ^ 2
        r0 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(aes_mult_02(s0)) ^ aes_mult_02(s0) ^  // 14*s0
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(s1) ^ s1 ^                            // 11*s1
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(aes_mult_02(s2)) ^ s2 ^               // 13*s2
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ s3;                                               // 9*s3
        r1 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ s0 ^                                              // 9*s0
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(aes_mult_02(s1)) ^ aes_mult_02(s1) ^  // 14*s1
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(s2) ^ s2 ^                            // 11*s2
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(aes_mult_02(s3)) ^ s3;                // 13*s3
        r2 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(aes_mult_02(s0)) ^ s0 ^               // 13*s0
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ s1 ^                                              // 9*s1
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(aes_mult_02(s2)) ^ aes_mult_02(s2) ^  // 14*s2
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(s3) ^ s3;                             // 11*s3
        r3 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(s0) ^ s0 ^                            // 11*s0
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(aes_mult_02(s1)) ^ s1 ^               // 13*s1
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ s2 ^                                              // 9*s2
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(aes_mult_02(s3)) ^ aes_mult_02(s3);   // 14*s3
        return {r3, r2, r1, r0};
    endfunction

    // Task to run a single test vector
    task automatic run_test(input logic [31:0] test_input, input string scenario);
        logic [31:0] expected_enc, expected_dec;
        logic [7:0] exp_y0, exp_y1;
        logic [7:0] col0, col1, col2, col3;

        // Apply input
        mix_in = test_input;
        #10; // Wait for combinational logic to settle

        // Compute expected values
        expected_enc = aes_mix_columns_enc(test_input);
        expected_dec = aes_mix_columns_dec(test_input);
        exp_y0 = expected_y0(test_input);
        exp_y1 = expected_y1(test_input);

        // Extract columns for diagnostic messages
        col0 = get_col(test_input, 0);
        col1 = get_col(test_input, 1);
        col2 = get_col(test_input, 2);
        col3 = get_col(test_input, 3);

        // Check encryption output
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_enc mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, test_input, expected_enc, mix_out_enc);
        end

        // Check decryption output
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, test_input, expected_dec, mix_out_dec);
        end

        // Since y[0] and y[1] are internal, we verify them indirectly:
        // If both mix_out_enc and mix_out_dec match the full AES specification,
        // it implies that the internal y[0] and y[1] computations are correct,
        // because the decryption output depends on them.
        //
        // We can also verify the expected y[0] and y[1] values are non-zero
        // as per the scenario requirements.
        if (scenario == "y0_input_nonzero") begin
            if (exp_y0 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y0_input_nonzero': expected y[0] is zero, but should be non-zero. col[2]=0x%02h, col[0]=0x%02h",
                       col2, col0);
            end
        end

        if (scenario == "y1_input_nonzero") begin
            if (exp_y1 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y1_input_nonzero': expected y[1] is zero, but should be non-zero. col[3]=0x%02h, col[1]=0x%02h",
                       col3, col1);
            end
        end

        if (scenario == "both_inputs_nonzero") begin
            if (exp_y0 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'both_inputs_nonzero': expected y[0] is zero, but should be non-zero. col[2]=0x%02h, col[0]=0x%02h",
                       col2, col0);
            end
            if (exp_y1 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'both_inputs_nonzero': expected y[1] is zero, but should be non-zero. col[3]=0x%02h, col[1]=0x%02h",
                       col3, col1);
            end
        end

        $display("  PASS: Scenario '%s' with input 0x%08h", scenario, test_input);
    endtask

    // Main test sequence
    initial begin
        // Test scenario: y0_input_nonzero
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // We need col[2] ^ col[0] != 0 so that y[0] is non-zero
        // Also ensure col[3] ^ col[1] == 0 so y[1] is zero (to isolate y0)
        $display("Testing scenario: y0_input_nonzero");
        run_test(32'h00_00_01_00, "y0_input_nonzero");  // col[2]=0x01, col[0]=0x00 => col[2]^col[0]=0x01 != 0; col[3]=0x00, col[1]=0x00 => y1=0
        run_test(32'h00_00_00_01, "y0_input_nonzero");  // col[2]=0x00, col[0]=0x01 => col[2]^col[0]=0x01 != 0
        run_test(32'h00_00_02_01, "y0_input_nonzero");  // col[2]=0x02, col[0]=0x01 => col[2]^col[0]=0x03 != 0
        run_test(32'h00_00_ff_00, "y0_input_nonzero");  // col[2]=0xff, col[0]=0x00 => col[2]^col[0]=0xff != 0
        run_test(32'h00_00_aa_55, "y0_input_nonzero");  // col[2]=0xaa, col[0]=0x55 => col[2]^col[0]=0xff != 0

        // Test scenario: y1_input_nonzero
        // y[1] = aes_mult_04(col[3] ^ col[1])
        // We need col[3] ^ col[1] != 0 so that y[1] is non-zero
        // Also ensure col[2] ^ col[0] == 0 so y[0] is zero (to isolate y1)
        $display("Testing scenario: y1_input_nonzero");
        run_test(32'h01_00_00_00, "y1_input_nonzero");  // col[3]=0x01, col[1]=0x00 => col[3]^col[1]=0x01 != 0; col[2]=0x00, col[0]=0x00 => y0=0
        run_test(32'h00_01_00_00, "y1_input_nonzero");  // col[3]=0x00, col[1]=0x01 => col[3]^col[1]=0x01 != 0
        run_test(32'h02_01_00_00, "y1_input_nonzero");  // col[3]=0x02, col[1]=0x01 => col[3]^col[1]=0x03 != 0
        run_test(32'hff_00_00_00, "y1_input_nonzero");  // col[3]=0xff, col[1]=0x00 => col[3]^col[1]=0xff != 0
        run_test(32'haa_55_00_00, "y1_input_nonzero");  // col[3]=0xaa, col[1]=0x55 => col[3]^col[1]=0xff != 0

        // Test scenario: both_inputs_nonzero
        // Both y[0] and y[1] should be non-zero
        $display("Testing scenario: both_inputs_nonzero");
        run_test(32'h01_00_01_00, "both_inputs_nonzero");  // col[3]=0x01, col[1]=0x00 => y1 non-zero; col[2]=0x01, col[0]=0x00 => y0 non-zero
        run_test(32'h00_01_00_01, "both_inputs_nonzero");  // col[3]=0x00, col[1]=0x01 => y1 non-zero; col[2]=0x00, col[0]=0x01 => y0 non-zero
        run_test(32'h02_01_02_01, "both_inputs_nonzero");  // both non-zero
        run_test(32'hff_00_ff_00, "both_inputs_nonzero");  // both non-zero
        run_test(32'haa_55_aa_55, "both_inputs_nonzero");  // both non-zero
        run_test(32'h12_34_56_78, "both_inputs_nonzero");  // random pattern
        run_test(32'h9a_bc_de_f0, "both_inputs_nonzero");  // random pattern
        run_test(32'h00_00_00_00, "both_inputs_nonzero");  // all zeros: y0=0, y1=0 (boundary case, but still valid to test)
        // Note: all zeros will have y0=0 and y1=0, but we include it for completeness.
        // The scenario name says "both_inputs_nonzero" but we also test zero case to ensure
        // the DUT handles it correctly. The check for non-zero is only for the specific scenarios.

        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
