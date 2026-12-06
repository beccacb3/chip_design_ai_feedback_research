module tb_REQ_GF_MULT_04;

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
    task check_output(logic [7:0] input_byte, logic [7:0] expected_enc, logic [7:0] expected_dec);
        begin
            // Set input
            mix_in = {input_byte, input_byte, input_byte, input_byte}; // Same byte for all four positions
            #1; // Wait for the DUT to process

            // Check encryption output
            if (mix_out_enc !== {expected_enc, expected_enc, expected_enc, expected_enc}) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption output mismatch for input %h: expected %h, got %h", input_byte, {expected_enc, expected_enc, expected_enc, expected_enc}, mix_out_enc);
            end

            // Check decryption output
            if (mix_out_dec !== {expected_dec, expected_dec, expected_dec, expected_dec}) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption output mismatch for input %h: expected %h, got %h", input_byte, {expected_dec, expected_dec, expected_dec, expected_dec}, mix_out_dec);
            end
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test cases for input bytes and expected outputs
        check_output(8'h00, 8'h00, 8'h00); // 0 * 4 = 0
        check_output(8'h01, 8'h04, 8'h01); // 1 * 4 = 4
        check_output(8'h02, 8'h08, 8'h02); // 2 * 4 = 8
        check_output(8'h03, 8'h0C, 8'h03); // 3 * 4 = 12
        check_output(8'h04, 8'h10, 8'h04); // 4 * 4 = 16
        check_output(8'h05, 8'h14, 8'h05); // 5 * 4 = 20
        check_output(8'h06, 8'h18, 8'h06); // 6 * 4 = 24
        check_output(8'h07, 8'h1C, 8'h07); // 7 * 4 = 28
        check_output(8'h08, 8'h20, 8'h08); // 8 * 4 = 32
        check_output(8'h09, 8'h24, 8'h09); // 9 * 4 = 36
        check_output(8'h0A, 8'h28, 8'h0A); // 10 * 4 = 40
        check_output(8'h0B, 8'h2C, 8'h0B); // 11 * 4 = 44
        check_output(8'h0C, 8'h30, 8'h0C); // 12 * 4 = 48
        check_output(8'h0D, 8'h34, 8'h0D); // 13 * 4 = 52
        check_output(8'h0E, 8'h38, 8'h0E); // 14 * 4 = 56
        check_output(8'h0F, 8'h3C, 8'h0F); // 15 * 4 = 60

        // Additional edge cases
        check_output(8'hFF, 8'hB7, 8'hFF); // 255 * 4 = 0xB7 (after reduction)
        check_output(8'h80, 8'h20, 8'h80); // 128 * 4 = 0x20 (after reduction)

        // If all checks pass
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
