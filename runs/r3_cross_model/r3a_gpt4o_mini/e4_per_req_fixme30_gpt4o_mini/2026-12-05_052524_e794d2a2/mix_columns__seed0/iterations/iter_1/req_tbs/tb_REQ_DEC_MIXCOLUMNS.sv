module tb_REQ_DEC_MIXCOLUMNS;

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

    // Task to check the output against expected values
    task check_output(logic [31:0] expected_enc, logic [31:0] expected_dec);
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
        mix_in = 32'h01_23_45_67; // Example non-zero input
        #10; // Wait for DUT to process
        check_output(32'h01_6A_6B_6C, 32'h01_23_45_67); // Expected values for encryption and decryption

        // Test case 2: All bytes distinct
        mix_in = 32'hAB_CD_EF_01; // Distinct bytes
        #10; // Wait for DUT to process
        check_output(32'hAB_6D_6E_6F, 32'hAB_CD_EF_01); // Expected values for encryption and decryption

        // Test case 3: Distinct y0 and y1
        mix_in = 32'hFE_DC_BA_98; // Example input
        #10; // Wait for DUT to process
        check_output(32'hFE_6D_6E_6F, 32'hFE_DC_BA_98); // Expected values for encryption and decryption

        // Test case 4: Zero input
        mix_in = 32'h00_00_00_00; // Zero input
        #10; // Wait for DUT to process
        check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs for zero input

        // If all checks pass
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end

endmodule
