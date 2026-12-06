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

    // ------------------------------------------------------------
    // GF(2^8) multiplication functions matching AES specification
    // ------------------------------------------------------------
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        return aes_mult_02(aes_mult_02(a));
    endfunction

    // ------------------------------------------------------------
    // Column extraction: col[0] is LSB byte [7:0], col[3] is MSB byte [31:24]
    // This matches the DUT's internal bit-slicing per the specification.
    // ------------------------------------------------------------
    function automatic logic [7:0] get_col(input logic [31:0] data, input int idx);
        logic [7:0] result;
        case (idx)
            0: result = data[7:0];
            1: result = data[15:8];
            2: result = data[23:16];
            3: result = data[31:24];
            default: result = 8'h00;
        endcase
        return result;
    endfunction

    // ------------------------------------------------------------
    // Expected y[0] = aes_mult_04(col[2] ^ col[0])
    // ------------------------------------------------------------
    function automatic logic [7:0] expected_y0(input logic [31:0] mix_in_val);
        logic [7:0] col0, col2;
        col0 = get_col(mix_in_val, 0);
        col2 = get_col(mix_in_val, 2);
        return aes_mult_04(col2 ^ col0);
    endfunction

    // ------------------------------------------------------------
    // Expected y[1] = aes_mult_04(col[3] ^ col[1])
    // ------------------------------------------------------------
    function automatic logic [7:0] expected_y1(input logic [31:0] mix_in_val);
        logic [7:0] col1, col3;
        col1 = get_col(mix_in_val, 1);
        col3 = get_col(mix_in_val, 3);
        return aes_mult_04(col3 ^ col1);
    endfunction

    // ------------------------------------------------------------
    // Full AES MixColumns for encryption (one column)
    // Input: 32-bit value {col[3], col[2], col[1], col[0]} (MSB to LSB)
    // Output: 32-bit value {r3, r2, r1, r0} (MSB to LSB)
    // ------------------------------------------------------------
    function automatic logic [31:0] aes_mix_columns_enc(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = get_col(col_in, 0);
        s1 = get_col(col_in, 1);
        s2 = get_col(col_in, 2);
        s3 = get_col(col_in, 3);
        // AES MixColumns matrix:
        // 2 3 1 1
        // 1 2 3 1
        // 1 1 2 3
        // 3 1 1 2
        r0 = aes_mult_02(s0) ^ aes_mult_02(s1) ^ s1 ^ s2 ^ s3;
        r1 = s0 ^ aes_mult_02(s1) ^ aes_mult_02(s2) ^ s2 ^ s3;
        r2 = s0 ^ s1 ^ aes_mult_02(s2) ^ aes_mult_02(s3) ^ s3;
        r3 = aes_mult_02(s0) ^ s0 ^ s1 ^ s2 ^ aes_mult_02(s3);
        return {r3, r2, r1, r0};
    endfunction

    // ------------------------------------------------------------
    // Full AES inverse MixColumns for decryption (one column)
    // Input: 32-bit value {col[3], col[2], col[1], col[0]} (MSB to LSB)
    // Output: 32-bit value {r3, r2, r1, r0} (MSB to LSB)
    // ------------------------------------------------------------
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
        // Using GF(2^8) multiplications:
        // 9  = ((2*2)*2) ^ 1
        // 11 = ((2*2)*2) ^ 2 ^ 1
        // 13 = ((2*2)*2) ^ (2*2) ^ 1
        // 14 = ((2*2)*2) ^ (2*2) ^ 2
        r0 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(aes_mult_02(s0)) ^ aes_mult_02(s0) ^
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(s1) ^ s1 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(aes_mult_02(s2)) ^ s2 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ s3;
        r1 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ s0 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(aes_mult_02(s1)) ^ aes_mult_02(s1) ^
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(s2) ^ s2 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(aes_mult_02(s3)) ^ s3;
        r2 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(aes_mult_02(s0)) ^ s0 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ s1 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ aes_mult_02(aes_mult_02(s2)) ^ aes_mult_02(s2) ^
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(s3) ^ s3;
        r3 = aes_mult_02(aes_mult_02(aes_mult_02(s0))) ^ aes_mult_02(s0) ^ s0 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s1))) ^ aes_mult_02(aes_mult_02(s1)) ^ s1 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s2))) ^ s2 ^
             aes_mult_02(aes_mult_02(aes_mult_02(s3))) ^ aes_mult_02(aes_mult_02(s3)) ^ aes_mult_02(s3);
        return {r3, r2, r1, r0};
    endfunction

    // ------------------------------------------------------------
    // Task to run a single test vector
    // ------------------------------------------------------------
    task automatic run_test(input logic [31:0] test_input, input string scenario);
        logic [31:0] expected_enc, expected_dec;
        logic [7:0]  exp_y0, exp_y1;
        logic [7:0]  col0, col1, col2, col3;

        // Apply input and wait for combinational settling
        mix_in = test_input;
        #10;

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

        // Verify y[0] and y[1] non-zero properties per scenario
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

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // --------------------------------------------------------
        // Scenario: y0_input_nonzero
        // y[0] = aes_mult_04(col[2] ^ col[0]) must be non-zero
        // y[1] = aes_mult_04(col[3] ^ col[1]) is zero (isolate y0)
        // --------------------------------------------------------
        $display("Testing scenario: y0_input_nonzero");
        // col[2]=0x01, col[0]=0x00 => col[2]^col[0]=0x01 != 0; col[3]=0x00, col[1]=0x00 => y1=0
        run_test(32'h00_00_01_00, "y0_input_nonzero");
        // col[2]=0x00, col[0]=0x01 => col[2]^col[0]=0x01 != 0
        run_test(32'h00_00_00_01, "y0_input_nonzero");
        // col[2]=0x02, col[0]=0x01 => col[2]^col[0]=0x03 != 0
        run_test(32'h00_00_02_01, "y0_input_nonzero");
        // col[2]=0xff, col[0]=0x00 => col[2]^col[0]=0xff != 0
        run_test(32'h00_00_ff_00, "y0_input_nonzero");
        // col[2]=0xaa, col[0]=0x55 => col[2]^col[0]=0xff != 0
        run_test(32'h00_00_aa_55, "y0_input_nonzero");

        // --------------------------------------------------------
        // Scenario: y1_input_nonzero
        // y[1] = aes_mult_04(col[3] ^ col[1]) must be non-zero
        // y[0] = aes_mult_04(col[2] ^ col[0]) is zero (isolate y1)
        // --------------------------------------------------------
        $display("Testing scenario: y1_input_nonzero");
        // col[3]=0x01, col[1]=0x00 => col[3]^col[1]=0x01 != 0; col[2]=0x00, col[0]=0x00 => y0=0
        run_test(32'h01_00_00_00, "y1_input_nonzero");
        // col[3]=0x00, col[1]=0x01 => col[3]^col[1]=0x01 != 0
        run_test(32'h00_01_00_00, "y1_input_nonzero");
        // col[3]=0x02, col[1]=0x01 => col[3]^col[1]=0x03 != 0
        run_test(32'h02_01_00_00, "y1_input_nonzero");
        // col[3]=0xff, col[1]=0x00 => col[3]^col[1]=0xff != 0
        run_test(32'hff_00_00_00, "y1_input_nonzero");
        // col[3]=0xaa, col[1]=0x55 => col[3]^col[1]=0xff != 0
        run_test(32'haa_55_00_00, "y1_input_nonzero");

        // --------------------------------------------------------
        // Scenario: both_inputs_nonzero
        // Both y[0] and y[1] must be non-zero
        // --------------------------------------------------------
        $display("Testing scenario: both_inputs_nonzero");
        // col[3]=0x01, col[1]=0x00 => y1 non-zero; col[2]=0x01, col[0]=0x00 => y0 non-zero
        run_test(32'h01_00_01_00, "both_inputs_nonzero");
        // col[3]=0x00, col[1]=0x01 => y1 non-zero; col[2]=0x00, col[0]=0x01 => y0 non-zero
        run_test(32'h00_01_00_01, "both_inputs_nonzero");
        // both non-zero
        run_test(32'h02_01_02_01, "both_inputs_nonzero");
        // both non-zero
        run_test(32'hff_00_ff_00, "both_inputs_nonzero");
        // both non-zero
        run_test(32'haa_55_aa_55, "both_inputs_nonzero");
        // random pattern
        run_test(32'h12_34_56_78, "both_inputs_nonzero");
        // random pattern
        run_test(32'h9a_bc_de_f0, "both_inputs_nonzero");
        // all zeros: y0=0, y1=0 (boundary case, DUT should still produce correct outputs)
        run_test(32'h00_00_00_00, "both_inputs_nonzero");

        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
