module tb_REQ_DEC_Y0_Y1;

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

    // Task to check y0 and y1 values
    // We cannot directly observe y[0] and y[1] from DUT outputs, but we can verify
    // that the decryption output is consistent with the expected y[0] and y[1] values.
    // The specification states:
    // y[0] = aes_mult_04(col[2] ^ col[0])
    // y[1] = aes_mult_04(col[3] ^ col[1])
    //
    // From the specification, mix_out_dec is derived from mix_out_enc using y[0:2].
    // We can verify the relationship by computing expected y[0] and y[1] and checking
    // that the DUT's mix_out_dec matches the expected decryption output computed
    // using those y values.
    //
    // However, the requirement specifically asks to verify the computation of y[0] and y[1].
    // Since these are internal signals, we need to verify them indirectly through
    // the decryption output or by checking the relationship between inputs and outputs.
    //
    // From the specification:
    // "mix_out_dec: This is the 32-bit output for the decryption process. It is derived
    // from mix_out_enc by applying an additional transformation using the y[0:2] signals
    // to reverse the MixColumns operation."
    //
    // We can verify y[0] and y[1] by checking that the decryption output correctly
    // inverts the encryption output. For a given input, if we compute the expected
    // encryption and decryption outputs using the standard AES MixColumns and
    // InvMixColumns matrices, we can verify the DUT outputs.
    //
    // But the requirement specifically targets y[0] and y[1] computation.
    // We can verify these by checking that mix_out_dec equals the expected value
    // computed using the standard InvMixColumns transformation, which internally
    // uses multiplications by 0x0e, 0x0b, 0x0d, 0x09.
    //
    // Alternatively, we can derive y[0] and y[1] from the relationship between
    // mix_out_enc and mix_out_dec. The specification says mix_out_dec is derived
    // from mix_out_enc using y[0:2]. We can compute expected y[0] and y[1] from
    // the inputs and verify that the DUT's decryption output is consistent.

    // Standard AES InvMixColumns matrix multiplication
    // The InvMixColumns transformation multiplies each column by the matrix:
    // [0e 0b 0d 09]
    // [09 0e 0b 0d]
    // [0d 09 0e 0b]
    // [0b 0d 09 0e]
    //
    // We'll compute the expected decryption output directly using GF(2^8) multiplications
    // and compare with the DUT's mix_out_dec.

    // GF(2^8) multiplication
    function automatic logic [7:0] gf_mult(input logic [7:0] a, input logic [7:0] b);
        logic [7:0] result;
        logic [7:0] temp_a;
        logic [7:0] temp_b;
        int i;
        result = 8'h00;
        temp_a = a;
        temp_b = b;
        for (i = 0; i < 8; i++) begin
            if (temp_b[0])
                result = result ^ temp_a;
            logic [7:0] carry;
            carry = {temp_a[6:0], 1'b0};
            if (temp_a[7])
                carry = carry ^ 8'h1b;
            temp_a = carry;
            temp_b = temp_b >> 1;
        end
        return result;
    endfunction

    // Expected InvMixColumns for a single column
    function automatic logic [31:0] expected_inv_mix_col(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = get_col(col_in, 0);
        s1 = get_col(col_in, 1);
        s2 = get_col(col_in, 2);
        s3 = get_col(col_in, 3);
        r0 = gf_mult(8'h0e, s0) ^ gf_mult(8'h0b, s1) ^ gf_mult(8'h0d, s2) ^ gf_mult(8'h09, s3);
        r1 = gf_mult(8'h09, s0) ^ gf_mult(8'h0e, s1) ^ gf_mult(8'h0b, s2) ^ gf_mult(8'h0d, s3);
        r2 = gf_mult(8'h0d, s0) ^ gf_mult(8'h09, s1) ^ gf_mult(8'h0e, s2) ^ gf_mult(8'h0b, s3);
        r3 = gf_mult(8'h0b, s0) ^ gf_mult(8'h0d, s1) ^ gf_mult(8'h09, s2) ^ gf_mult(8'h0e, s3);
        return {r3, r2, r1, r0};
    endfunction

    // Expected MixColumns for encryption
    function automatic logic [31:0] expected_mix_col(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = get_col(col_in, 0);
        s1 = get_col(col_in, 1);
        s2 = get_col(col_in, 2);
        s3 = get_col(col_in, 3);
        r0 = gf_mult(8'h02, s0) ^ gf_mult(8'h03, s1) ^ s2 ^ s3;
        r1 = s0 ^ gf_mult(8'h02, s1) ^ gf_mult(8'h03, s2) ^ s3;
        r2 = s0 ^ s1 ^ gf_mult(8'h02, s2) ^ gf_mult(8'h03, s3);
        r3 = gf_mult(8'h03, s0) ^ s1 ^ s2 ^ gf_mult(8'h02, s3);
        return {r3, r2, r1, r0};
    endfunction

    // Compute expected y[0] and y[1] from inputs
    function automatic logic [7:0] expected_y0(input logic [31:0] data);
        logic [7:0] col0, col2;
        col0 = get_col(data, 0);
        col2 = get_col(data, 2);
        return aes_mult_04(col2 ^ col0);
    endfunction

    function automatic logic [7:0] expected_y1(input logic [31:0] data);
        logic [7:0] col1, col3;
        col1 = get_col(data, 1);
        col3 = get_col(data, 3);
        return aes_mult_04(col3 ^ col1);
    endfunction

    // Task to run a single test vector
    task automatic run_test(input logic [31:0] test_input, input string scenario);
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        logic [7:0] exp_y0, exp_y1;
        logic [31:0] actual_enc, actual_dec;
        
        // Apply input
        mix_in = test_input;
        #10; // Wait for combinational logic to settle
        
        // Capture outputs
        actual_enc = mix_out_enc;
        actual_dec = mix_out_dec;
        
        // Compute expected values
        expected_enc = expected_mix_col(test_input);
        expected_dec = expected_inv_mix_col(test_input);
        exp_y0 = expected_y0(test_input);
        exp_y1 = expected_y1(test_input);
        
        // Check encryption output (sanity check)
        if (actual_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario %s: Encryption output mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, test_input, expected_enc, actual_enc);
        end
        
        // Check decryption output
        // The decryption output depends on correct computation of y[0] and y[1].
        // If y[0] or y[1] is incorrect, the decryption output will be wrong.
        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario %s: Decryption output mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h. This indicates y[0] or y[1] computation is incorrect. Expected y[0]=0x%02h, y[1]=0x%02h",
                   scenario, test_input, expected_dec, actual_dec, exp_y0, exp_y1);
        end
        
        // Additional verification: We can verify y[0] and y[1] indirectly by checking
        // that the relationship between encryption and decryption outputs holds.
        // The InvMixColumns should invert MixColumns.
        // If we apply MixColumns to the input and then apply InvMixColumns to the result,
        // we should get back the original input.
        // We already check that actual_dec matches expected_inv_mix_col(test_input).
        // But we can also check that applying expected InvMixColumns to actual_enc
        // gives back the original input.
        // This is a stronger check that the internal y[0] and y[1] values are correct.
        
        // Re-compute expected decryption from actual encryption output
        // If the DUT's y[0] and y[1] are correct, then actual_dec should equal
        // expected_inv_mix_col(test_input). We already checked that.
        
        // For a more direct check of y[0] and y[1], we can use the fact that
        // the decryption output can be expressed in terms of the encryption output
        // and the y values. However, the exact relationship depends on the DUT's
        // internal implementation. We'll rely on the end-to-end check above.
        
        $display("Scenario %s passed: Input=0x%08h, Enc=0x%08h, Dec=0x%08h, y[0]=0x%02h, y[1]=0x%02h",
                 scenario, test_input, actual_enc, actual_dec, exp_y0, exp_y1);
    endtask

    // Test stimulus
    initial begin
        // Wait for initial stabilization
        #5;
        
        // Scenario: y0_input_nonzero
        // col[2] ^ col[0] != 0, so y[0] = aes_mult_04(nonzero) != 0
        // col[3] ^ col[1] == 0, so y[1] = 0
        run_test(32'h00_00_FF_00, "y0_input_nonzero"); // col[0]=0x00, col[1]=0x00, col[2]=0xFF, col[3]=0x00
        run_test(32'h00_00_AA_55, "y0_input_nonzero_2"); // col[0]=0x55, col[1]=0x00, col[2]=0xAA, col[3]=0x00
        
        // Scenario: y1_input_nonzero
        // col[2] ^ col[0] == 0, so y[0] = 0
        // col[3] ^ col[1] != 0, so y[1] = aes_mult_04(nonzero) != 0
        run_test(32'h00_FF_00_00, "y1_input_nonzero"); // col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0xFF
        run_test(32'hAA_55_00_00, "y1_input_nonzero_2"); // col[0]=0x00, col[1]=0x00, col[2]=0x55, col[3]=0xAA
        
        // Scenario: both_inputs_nonzero
        // col[2] ^ col[0] != 0, so y[0] != 0
        // col[3] ^ col[1] != 0, so y[1] != 0
        run_test(32'hFF_AA_55_00, "both_inputs_nonzero"); // col[0]=0x00, col[1]=0x55, col[2]=0xAA, col[3]=0xFF
        run_test(32'h12_34_56_78, "both_inputs_nonzero_2"); // col[0]=0x78, col[1]=0x56, col[2]=0x34, col[3]=0x12
        run_test(32'hFF_FF_FF_FF, "both_inputs_nonzero_all_ones");
        run_test(32'h00_00_00_00, "both_inputs_zero"); // Edge case: all zeros, y[0]=0, y[1]=0
        
        // Additional corner cases
        // Test with values that cause overflow in aes_mult_04 (high bit set)
        run_test(32'h80_80_80_80, "high_bit_set");
        run_test(32'h01_02_04_08, "various_values");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
