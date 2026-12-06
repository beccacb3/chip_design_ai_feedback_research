module tb_REQ_GF_MULT_04;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the output against expected values
    task check_output(input [31:0] expected_enc, input [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_enc mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_dec mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec);
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test case 1: y0_upper_bits_00
        mix_in = 8'h00; // Input 0
        #10; // Wait for output to settle
        check_output(32'h00000000, 32'h00000000); // Expected outputs

        // Test case 2: y0_upper_bits_01
        mix_in = 8'h01; // Input 1
        #10; // Wait for output to settle
        check_output(32'h00000004, 32'h00000001); // Expected outputs

        // Test case 3: y0_upper_bits_10
        mix_in = 8'h02; // Input 2
        #10; // Wait for output to settle
        check_output(32'h00000008, 32'h00000002); // Expected outputs

        // Test case 4: y0_upper_bits_11
        mix_in = 8'h03; // Input 3
        #10; // Wait for output to settle
        check_output(32'h0000000C, 32'h00000003); // Expected outputs

        // Test case 5: y1_upper_bits_00
        mix_in = 8'h00; // Input 0
        #10; // Wait for output to settle
        check_output(32'h00000000, 32'h00000000); // Expected outputs

        // Test case 6: y1_upper_bits_01
        mix_in = 8'h01; // Input 1
        #10; // Wait for output to settle
        check_output(32'h00000004, 32'h00000001); // Expected outputs

        // Test case 7: y1_upper_bits_10
        mix_in = 8'h02; // Input 2
        #10; // Wait for output to settle
        check_output(32'h00000008, 32'h00000002); // Expected outputs

        // Test case 8: y1_upper_bits_11
        mix_in = 8'h03; // Input 3
        #10; // Wait for output to settle
        check_output(32'h0000000C, 32'h00000003); // Expected outputs

        // All tests passed
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
