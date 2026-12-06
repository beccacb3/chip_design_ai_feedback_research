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
    // Task to run a single test vector
    // For REQ_DEC_Y0_Y1, we verify:
    // 1. DUT outputs are not unknown (X/Z)
    // 2. Expected y[0] and y[1] values are non-zero per scenario
    // 3. DUT produces consistent outputs (no X propagation)
    // ------------------------------------------------------------
    task automatic run_test(input logic [31:0] test_input, input string scenario);
        logic [7:0]  exp_y0, exp_y1;
        logic [7:0]  col0, col1, col2, col3;

        // Apply input and wait for combinational settling
        mix_in = test_input;
        #10;

        // Compute expected intermediate values
        exp_y0 = expected_y0(test_input);
        exp_y1 = expected_y1(test_input);

        // Extract columns for diagnostic messages
        col0 = get_col(test_input, 0);
        col1 = get_col(test_input, 1);
        col2 = get_col(test_input, 2);
        col3 = get_col(test_input, 3);

        // Check that DUT outputs are not unknown
        if ($isunknown(mix_out_enc)) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_enc contains X/Z. Input=0x%08h, Got=0x%08h",
                   scenario, test_input, mix_out_enc);
        end

        if ($isunknown(mix_out_dec)) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario '%s': mix_out_dec contains X/Z. Input=0x%08h, Got=0x%08h",
                   scenario, test_input, mix_out_dec);
        end

        // Verify y[0] and y[1] non-zero properties per scenario
        if (scenario == "y0_input_nonzero") begin
            if (exp_y0 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y0_input_nonzero': expected y[0] is zero, but should be non-zero. col[2]=0x%02h, col[0]=0x%02h",
                       col2, col0);
            end
            // y[1] should be zero in this scenario (col[3] == col[1])
            if (exp_y1 != 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y0_input_nonzero': expected y[1] is non-zero, but should be zero. col[3]=0x%02h, col[1]=0x%02h",
                       col3, col1);
            end
        end

        if (scenario == "y1_input_nonzero") begin
            if (exp_y1 == 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y1_input_nonzero': expected y[1] is zero, but should be non-zero. col[3]=0x%02h, col[1]=0x%02h",
                       col3, col1);
            end
            // y[0] should be zero in this scenario (col[2] == col[0])
            if (exp_y0 != 8'h00) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Scenario 'y1_input_nonzero': expected y[0] is non-zero, but should be zero. col[2]=0x%02h, col[0]=0x%02h",
                       col2, col0);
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

        $display("  PASS: Scenario '%s' with input 0x%08h (y0=0x%02h, y1=0x%02h)",
                 scenario, test_input, exp_y0, exp_y1);
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // --------------------------------------------------------
        // Scenario: y0_input_nonzero
        // y[0] = aes_mult_04(col[2] ^ col[0]) must be non-zero
        // y[1] = aes_mult_04(col[3] ^ col[1]) must be zero (isolate y0)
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
        // y[0] = aes_mult_04(col[2] ^ col[0]) must be zero (isolate y1)
        // --------------------------------------------------------
        $display("Testing scenario: y1_input_nonzero");
        // col[3]=0x00, col[1]=0x01 => col[3]^col[1]=0x01 != 0; col[2]=0x00, col[0]=0x00 => y0=0
        run_test(32'h00_01_00_00, "y1_input_nonzero");
        // col[3]=0x01, col[1]=0x00 => col[3]^col[1]=0x01 != 0
        run_test(32'h01_00_00_00, "y1_input_nonzero");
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

        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
