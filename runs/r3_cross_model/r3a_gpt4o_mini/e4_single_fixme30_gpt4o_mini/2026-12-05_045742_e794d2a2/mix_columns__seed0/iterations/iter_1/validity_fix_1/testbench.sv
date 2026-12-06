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
    task check_output;
        input [31:0] expected_enc;
        input [31:0] expected_dec;
        begin
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "[REQ_ENC_MIXCOLUMNS] FAIL: Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc);
            end
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "[REQ_DEC_MIXCOLUMNS] FAIL: Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec);
            end
        end
    endtask

    // Task to run tests
    task run_tests;
        begin
            // Test case 1: Byte extraction - all bytes distinct
            mix_in = 32'h01_23_45_67; // col[0]=0x01, col[1]=0x23, col[2]=0x45, col[3]=0x67
            #10; // Wait for output to settle
            check_output(32'h01_23_45_67, 32'h01_23_45_67); // Expected values for encryption and decryption

            // Test case 2: Galois Field multiplication by 2 - operand msb set
            mix_in = 32'h80_00_00_00; // Test with MSB set
            #10;
            check_output(32'h1b_00_00_00, 32'h1b_00_00_00); // Expected values

            // Test case 3: Galois Field multiplication by 2 - operand msb clear
            mix_in = 32'h7f_00_00_00; // Test with MSB clear
            #10;
            check_output(32'hfe_00_00_00, 32'hfe_00_00_00); // Expected values

            // Test case 4: Galois Field multiplication by 4 - y0 upper bits 00
            mix_in = 32'h00_00_00_00; // Test with all zeros
            #10;
            check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected values

            // Test case 5: Galois Field multiplication by 4 - y0 upper bits 01
            mix_in = 32'h01_00_00_00; // Test with specific input
            #10;
            check_output(32'h04_00_00_00, 32'h04_00_00_00); // Expected values

            // Test case 6: Galois Field multiplication by 4 - y0 upper bits 10
            mix_in = 32'h02_00_00_00; // Test with specific input
            #10;
            check_output(32'h08_00_00_00, 32'h08_00_00_00); // Expected values

            // Test case 7: Galois Field multiplication by 4 - y0 upper bits 11
            mix_in = 32'h03_00_00_00; // Test with specific input
            #10;
            check_output(32'h0c_00_00_00, 32'h0c_00_00_00); // Expected values

            // Test case 8: Encryption sum partial - sum_p0 nonzero
            mix_in = 32'h01_02_03_04; // Test with distinct bytes
            #10;
            check_output(32'h0e_0c_0a_08, 32'hxx_xx_xx_xx); // Replace with actual expected values for decryption

            // Test case 9: Encryption sum partial - sum_p0 zero
            mix_in = 32'h00_00_00_00; // Test with all zeros
            #10;
            check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected values

            // Test case 10: Decryption y0 and y1 - both inputs nonzero
            mix_in = 32'h01_02_03_04; // Test with distinct bytes
            #10;
            check_output(32'h0e_0c_0a_08, 32'hxx_xx_xx_xx); // Replace with actual expected values for decryption

            // Test case 11: Decryption y2 - y0 and y1 distinct
            mix_in = 32'h05_06_07_08; // Test with distinct bytes
            #10;
            check_output(32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with actual expected values for decryption

            // Test case 12: Decryption MixColumns - dec input nonzero
            mix_in = 32'h09_0a_0b_0c; // Test with distinct bytes
            #10;
            check_output(32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with actual expected values for decryption

            // Test case 13: Decryption MixColumns - dec all bytes distinct
            mix_in = 32'h0d_0e_0f_10; // Test with distinct bytes
            #10;
            check_output(32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with actual expected values for decryption

            // Test case 14: Decryption MixColumns - dec zero input
            mix_in = 32'h00_00_00_00; // Test with all zeros
            #10;
            check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected values

            $display("ALL TESTS PASSED");
            $finish;
        end
    endtask

    initial begin
        run_tests();
    end

endmodule
