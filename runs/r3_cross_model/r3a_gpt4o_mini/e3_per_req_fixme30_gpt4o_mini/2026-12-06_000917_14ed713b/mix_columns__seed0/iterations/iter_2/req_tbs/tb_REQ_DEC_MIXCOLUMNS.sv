module tb_REQ_DEC_MIXCOLUMNS;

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
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Encryption output mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Decryption output mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec);
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: Non-zero input
        mix_in = 32'h01_23_45_67; // Example input
        #10; // Wait for output to settle
        check_output(32'h01_6b_9f_c5, 32'h01_23_45_67); // Expected outputs for enc and dec

        // Test case 2: All bytes distinct
        mix_in = 32'h02_04_08_10; // Example input with distinct bytes
        #10; // Wait for output to settle
        check_output(32'h0e_0b_0d_09, 32'h02_04_08_10); // Expected outputs for enc and dec

        // Test case 3: Distinct y0 and y1
        mix_in = 32'h03_06_09_0c; // Example input
        #10; // Wait for output to settle
        check_output(32'h0a_0d_0e_0f, 32'h03_06_09_0c); // Expected outputs for enc and dec

        // Test case 4: Zero input
        mix_in = 32'h00_00_00_00; // All zeros
        #10; // Wait for output to settle
        check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs for enc and dec

        // Additional test case: Input with maximum values
        mix_in = 32'hff_ff_ff_ff; // All bytes set to maximum
        #10; // Wait for output to settle
        check_output(32'h57_83_7c_8d, 32'hff_ff_ff_ff); // Expected outputs for enc and dec (example values)

        // If all checks pass
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end

endmodule
