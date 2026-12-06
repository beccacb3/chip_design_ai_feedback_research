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

    // Task to check the output against expected value
    task check_output(input [31:0] expected_enc);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_enc mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test case 1: Input 0
        mix_in = 32'h00000000; // Input 0
        #10; // Wait for output to settle
        check_output(32'h00000000); // Expected output

        // Test case 2: Input 1
        mix_in = 32'h00000001; // Input 1
        #10;
        check_output(32'h00000004); // Expected output

        // Test case 3: Input 2
        mix_in = 32'h00000002; // Input 2
        #10;
        check_output(32'h00000008); // Expected output

        // Test case 4: Input 3
        mix_in = 32'h00000003; // Input 3
        #10;
        check_output(32'h0000000C); // Expected output

        // Test case 5: Input 4
        mix_in = 32'h00000004; // Input 4
        #10;
        check_output(32'h00000010); // Expected output

        // Test case 6: Input 5
        mix_in = 32'h00000005; // Input 5
        #10;
        check_output(32'h00000014); // Expected output

        // Test case 7: Input 6
        mix_in = 32'h00000006; // Input 6
        #10;
        check_output(32'h00000018); // Expected output

        // Test case 8: Input 7
        mix_in = 32'h00000007; // Input 7
        #10;
        check_output(32'h0000001C); // Expected output

        // If all tests pass
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
