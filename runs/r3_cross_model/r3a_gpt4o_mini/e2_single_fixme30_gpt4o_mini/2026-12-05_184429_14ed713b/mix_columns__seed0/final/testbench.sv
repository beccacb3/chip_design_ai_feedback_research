module tb_mix_columns;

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

    // Task to check expected output against actual output
    task check_output(reg [31:0] expected_enc, reg [31:0] expected_dec);
        begin
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "[REQ_ENC_MIXCOLUMNS] FAIL: Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc);
            end
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "[REQ_DEC_MIXCOLUMNS] FAIL: Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec);
            end
        end
    endtask

    // Task to test byte extraction
    task test_byte_extraction;
        begin
            mix_in = 32'h12345678; // Test distinct bytes
            #20; // Wait for DUT to process
            check_output(32'h12345678, 32'h00000000); // Expected outputs
        end
    endtask

    // Task to test Galois Field multiplication by 2
    task test_gf_mult_02;
        begin
            mix_in = 32'h01; // Test operand with MSB clear
            #20; // Wait for DUT to process
            check_output(32'h02, 32'h00); // Expected outputs

            mix_in = 32'h80; // Test operand with MSB set
            #20; // Wait for DUT to process
            check_output(32'h1b, 32'h00); // Expected outputs
        end
    endtask

    // Task to test Galois Field multiplication by 4
    task test_gf_mult_04;
        begin
            mix_in = 32'h01; // Test y0 upper bits 00
            #20; // Wait for DUT to process
            check_output(32'h04, 32'h00); // Expected outputs

            mix_in = 32'h40; // Test y0 upper bits 01
            #20; // Wait for DUT to process
            check_output(32'h10, 32'h00); // Expected outputs

            mix_in = 32'h80; // Test y0 upper bits 10
            #20; // Wait for DUT to process
            check_output(32'h20, 32'h00); // Expected outputs

            mix_in = 32'hC0; // Test y0 upper bits 11
            #20; // Wait for DUT to process
            check_output(32'h30, 32'h00); // Expected outputs
        end
    endtask

    // Task to test encryption sum partials
    task test_enc_sum_partial;
        begin
            mix_in = 32'h01020304; // Test non-zero sum
            #20; // Wait for DUT to process
            check_output(32'h0e0c0a08, 32'h00); // Expected outputs based on AES MixColumns

            mix_in = 32'h00000000; // Test zero sum
            #20; // Wait for DUT to process
            check_output(32'h00, 32'h00); // Expected outputs
        end
    endtask

    // Task to test encryption MixColumns
    task test_enc_mixcolumns;
        begin
            mix_in = 32'h01020304; // Test all bytes distinct
            #20; // Wait for DUT to process
            check_output(32'h0e0c0a08, 32'h00); // Expected outputs based on AES MixColumns
        end
    endtask

    // Task to test decryption intermediate values
    task test_dec_y0_y1;
        begin
            mix_in = 32'h01020304; // Test both inputs non-zero
            #20; // Wait for DUT to process
            check_output(32'h0e0c0a08, 32'h00); // Expected outputs based on inverse MixColumns
        end
    endtask

    // Task to test decryption MixColumns
    task test_dec_mixcolumns;
        begin
            mix_in = 32'h0e0c0a08; // Test non-zero input
            #20; // Wait for DUT to process
            check_output(32'h01020304, 32'h00); // Expected outputs based on inverse MixColumns
        end
    endtask

    // Main test sequence
    initial begin
        mix_in = 32'h00000000; // Initialize input
        test_byte_extraction();
        test_gf_mult_02();
        test_gf_mult_04();
        test_enc_sum_partial();
        test_enc_mixcolumns();
        test_dec_y0_y1();
        test_dec_mixcolumns();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
