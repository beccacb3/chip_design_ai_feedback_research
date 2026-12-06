module tb_REQ_GF_MULT_04;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_in(mix_in)
    );

    // Task to check the output against expected values
    task check_output(input [31:0] expected_enc);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_enc mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test case 1: y0_upper_bits_00
        mix_in = 32'h00000000; // Input 0
        #10; // Wait for output to settle
        check_output(32'h00000000); // Expected output

        // Test case 2: y0_upper_bits_01
        mix_in = 32'h00000001; // Input 1
        #10; // Wait for output to settle
        check_output(32'h00000004); // Expected output

        // Test case 3: y0_upper_bits_10
        mix_in = 32'h00000002; // Input 2
        #10; // Wait for output to settle
        check_output(32'h00000008); // Expected output

        // Test case 4: y0_upper_bits_11
        mix_in = 32'h00000003; // Input 3
        #10; // Wait for output to settle
        check_output(32'h0000000C); // Expected output

        // Additional test cases for higher values
        // Test case 5: y1_upper_bits_00
        mix_in = 32'h00000004; // Input 4
        #10; // Wait for output to settle
        check_output(32'h00000010); // Expected output

        // Test case 6: y1_upper_bits_01
        mix_in = 32'h00000005; // Input 5
        #10; // Wait for output to settle
        check_output(32'h00000014); // Expected output

        // Test case 7: y1_upper_bits_10
        mix_in = 32'h00000006; // Input 6
        #10; // Wait for output to settle
        check_output(32'h00000018); // Expected output

        // Test case 8: y1_upper_bits_11
        mix_in = 32'h00000007; // Input 7
        #10; // Wait for output to settle
        check_output(32'h0000001C); // Expected output

        // All tests passed
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
