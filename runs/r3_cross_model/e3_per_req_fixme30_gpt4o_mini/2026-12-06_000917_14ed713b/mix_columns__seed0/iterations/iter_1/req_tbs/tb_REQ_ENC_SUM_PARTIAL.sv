module tb_REQ_ENC_SUM_PARTIAL;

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

    // Task to apply input and check expected output
    task check_sum_p(logic [31:0] input_val, logic [31:0] expected_enc, logic [31:0] expected_dec);
        begin
            mix_in = input_val;
            #1; // Wait for the DUT to process
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc);
            end
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Test case 1: sum_p0_nonzero
        check_sum_p(32'h01_02_03_04, 32'h02_03_01_04, 32'h04_01_02_03); // Expected values based on AES MixColumns

        // Test case 2: sum_p0_zero
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00, 32'h00_00_00_00); // Expected values for zero input

        // Test case 3: sum_p3_nonzero
        check_sum_p(32'h05_06_07_08, 32'h06_07_05_08, 32'h08_05_06_07); // Expected values based on AES MixColumns

        // Test case 4: sum_p3_zero
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00, 32'h00_00_00_00); // Expected values for zero input

        // If all checks pass
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
