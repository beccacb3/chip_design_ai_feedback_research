module tb_REQ_ENC_SUM_PARTIAL;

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

    // Task to check the sum_p values
    task check_sum_p(input [31:0] expected_enc, input [31:0] expected_dec);
        // Wait for the DUT to settle
        #1; // Small delay to allow DUT to process
        // Check encryption output
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Encryption output mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
        // Check decryption output
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Decryption output mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec);
        end
    endtask

    // Test scenarios
    initial begin
        // Test case 1: sum_p0_nonzero
        mix_in = 32'h01_02_03_04; // col[0] = 01, col[1] = 02, col[2] = 03, col[3] = 04
        check_sum_p(32'h03_01_02_03, 32'h04_02_01_02); // Expected outputs based on AES MixColumns

        // Test case 2: sum_p0_zero
        mix_in = 32'h00_00_00_00; // All zeros
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs

        // Test case 3: sum_p3_nonzero
        mix_in = 32'h05_06_07_08; // col[0] = 05, col[1] = 06, col[2] = 07, col[3] = 08
        check_sum_p(32'h0B_0D_0F_0B, 32'h08_0A_0C_0E); // Expected outputs based on AES MixColumns

        // Test case 4: sum_p3_zero
        mix_in = 32'hFF_FF_FF_FF; // All ones
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs based on AES MixColumns

        // If all checks pass
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
