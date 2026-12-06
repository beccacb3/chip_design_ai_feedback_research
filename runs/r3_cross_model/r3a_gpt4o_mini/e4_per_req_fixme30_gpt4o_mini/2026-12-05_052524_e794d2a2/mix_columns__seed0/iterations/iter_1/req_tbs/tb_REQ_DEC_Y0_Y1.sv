module tb_REQ_DEC_Y0_Y1;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the outputs against expected values
    task check_outputs(logic [31:0] expected_enc, logic [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec);
        end
    endtask

    // Task to apply test vectors
    task apply_test_vector(logic [31:0] input_vector, logic [31:0] expected_enc, logic [31:0] expected_dec);
        mix_in = input_vector;
        #1; // Wait for the DUT to process
        check_outputs(expected_enc, expected_dec);
    endtask

    // Test scenarios
    initial begin
        // Test case 1: y0_input_nonzero
        apply_test_vector(32'h01_02_03_04, 32'h03_04_09_0A, 32'hxx_xx_xx_xx); // Replace with expected values for mix_out_dec

        // Test case 2: y1_input_nonzero
        apply_test_vector(32'h05_06_07_08, 32'hxx_xx_xx_xx, 32'h0C_0D_10_11); // Replace with expected values for mix_out_enc

        // Test case 3: both_inputs_nonzero
        apply_test_vector(32'h09_0A_0B_0C, 32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with expected values for both outputs

        // If all tests pass
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
