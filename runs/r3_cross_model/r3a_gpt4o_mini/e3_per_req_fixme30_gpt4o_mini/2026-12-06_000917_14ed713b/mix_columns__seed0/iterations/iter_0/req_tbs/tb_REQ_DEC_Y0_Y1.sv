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

    // Task to check the output for y[0] and y[1]
    task check_outputs(logic [31:0] expected_y0, logic [31:0] expected_y1);
        // Wait for the DUT to settle
        #1;
        if (mix_out_dec !== expected_y0) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected y[0] = %h, got %h", expected_y0, mix_out_dec);
        end
        if (mix_out_enc !== expected_y1) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected y[1] = %h, got %h", expected_y1, mix_out_enc);
        end
    endtask

    // Function to perform aes_mult_04 operation
    function logic [7:0] aes_mult_04(logic [7:0] input);
        logic [7:0] result;
        result = (input << 2);
        if (input[6]) result ^= 8'h1b; // Reduce by irreducible polynomial if necessary
        return result;
    endfunction

    // Function to perform aes_mult_02 operation
    function logic [7:0] aes_mult_02(logic [7:0] input);
        logic [7:0] result;
        result = (input << 1);
        if (input[7]) result ^= 8'h1b; // Reduce by irreducible polynomial if necessary
        return result;
    endfunction

    // Test scenarios
    initial begin
        // Test case 1: y0_input_nonzero
        mix_in = 32'h00000001; // col[0] = 0x01, col[1] = 0x00, col[2] = 0x00, col[3] = 0x00
        #1; // Wait for DUT to process
        check_outputs(aes_mult_04(8'h00), aes_mult_04(8'h00)); // y[0] = aes_mult_04(0x00), y[1] = aes_mult_04(0x00)

        // Test case 2: y1_input_nonzero
        mix_in = 32'h00000002; // col[0] = 0x02, col[1] = 0x00, col[2] = 0x00, col[3] = 0x00
        #1; // Wait for DUT to process
        check_outputs(aes_mult_04(8'h00), aes_mult_04(8'h00)); // y[0] = aes_mult_04(0x00), y[1] = aes_mult_04(0x00)

        // Test case 3: both_inputs_nonzero
        mix_in = 32'h01020304; // col[0] = 0x01, col[1] = 0x02, col[2] = 0x03, col[3] = 0x04
        #1; // Wait for DUT to process
        check_outputs(aes_mult_04(8'h03 ^ 8'h01), aes_mult_04(8'h04 ^ 8'h02)); // y[0] = aes_mult_04(0x02), y[1] = aes_mult_04(0x02)

        // If all checks pass
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
