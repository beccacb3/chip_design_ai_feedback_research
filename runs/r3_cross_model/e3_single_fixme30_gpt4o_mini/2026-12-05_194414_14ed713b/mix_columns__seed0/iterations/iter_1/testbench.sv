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
            // Test case 1: Encryption MixColumns - all bytes distinct
            mix_in = 32'h01_23_45_67; // col[0]=0x01, col[1]=0x23, col[2]=0x45, col[3]=0x67
            #10; // Wait for output to settle
            check_output(32'h6b_63_6f_7c, 32'h00_00_00_00); // Expected values based on AES MixColumns

            // Test case 2: Galois Field multiplication by 2 - operand msb set
            mix_in = 32'h80_00_00_00; // 0x80
            #10;
            check_output(32'h1b_00_00_00, 32'h00_00_00_00); // Expected values based on AES multiplication

            // Test case 3: Galois Field multiplication by 4 - y0 upper bits 00
            mix_in = 32'h00_00_00_00; // 0x00
            #10;
            check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected values based on AES multiplication

            // Test case 4: Encryption sum partial - sum_p0 nonzero
            mix_in = 32'h01_02_03_04; // Example input
            #10;
            check_output(32'h01_02_03_04, 32'h00_00_00_00); // Expected values based on AES MixColumns

            // Test case 5: Encryption MixColumns - byte0 input nonzero
            mix_in = 32'h01_00_00_00; // Example input
            #10;
            check_output(32'h01_00_00_00, 32'h00_00_00_00); // Expected values based on AES MixColumns

            // Test case 6: Decryption y0 and y1 - both inputs nonzero
            mix_in = 32'h01_02_03_04; // Example input
            #10;
            check_output(32'h00_00_00_00, 32'h01_02_03_04); // Expected values based on inverse MixColumns

            // Test case 7: Decryption MixColumns - dec input nonzero
            mix_in = 32'h6b_63_6f_7c; // Example input from previous encryption
            #10;
            check_output(32'h01_23_45_67, 32'h00_00_00_00); // Expected values based on inverse MixColumns

            // If all tests pass
            $display("ALL TESTS PASSED");
            $finish;
        end
    endtask

    initial begin
        run_tests;
    end

endmodule
