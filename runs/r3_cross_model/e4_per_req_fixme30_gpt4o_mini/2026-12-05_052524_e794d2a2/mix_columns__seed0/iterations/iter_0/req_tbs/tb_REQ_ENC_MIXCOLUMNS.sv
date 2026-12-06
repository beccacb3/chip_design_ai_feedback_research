module tb_REQ_ENC_MIXCOLUMNS;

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
    task check_output(input [31:0] expected_enc);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc);
        end
    endtask

    // Function to perform AES multiplication by 2
    function [7:0] aes_mult_02(input [7:0] byte);
        begin
            aes_mult_02 = {byte[6:0], 1'b0} ^ (byte[7] ? 8'h1b : 8'h00);
        end
    endfunction

    // Function to perform AES multiplication by 4
    function [7:0] aes_mult_04(input [7:0] byte);
        begin
            aes_mult_04 = aes_mult_02(aes_mult_02(byte));
        end
    endfunction

    // Test scenarios
    initial begin
        // Test case 1: byte0_input_nonzero
        mix_in = 32'h01_00_00_00; // Only the first byte is non-zero
        #10; // Wait for DUT to process
        check_output(32'h02_00_00_00); // Expected output after MixColumns

        // Test case 2: byte3_input_nonzero
        mix_in = 32'h00_00_00_01; // Only the last byte is non-zero
        #10; // Wait for DUT to process
        check_output(32'h00_00_00_02); // Expected output after MixColumns

        // Test case 3: all_bytes_distinct
        mix_in = 32'h01_02_03_04; // All bytes distinct
        #10; // Wait for DUT to process
        check_output(32'h0e_0b_0d_09); // Expected output after MixColumns

        // If all tests pass
        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        $finish;
    end

endmodule
