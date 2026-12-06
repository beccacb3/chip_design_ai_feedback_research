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

    // Task to check the expected output against the actual output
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

    // Task to perform the MixColumns encryption transformation
    task test_mix_columns(input [31:0] test_input, input [31:0] expected_output);
        begin
            mix_in = test_input;
            #10; // Wait for the DUT to process the input
            check_output(expected_output);
        end
    endtask

    initial begin
        // Initialize mix_in to a known value
        mix_in = 32'h00000000;

        // Test case 1: byte0_input_nonzero
        test_mix_columns(32'h01_02_03_04, 32'h02_03_01_04); // Replace with actual expected value

        // Test case 2: byte3_input_nonzero
        test_mix_columns(32'h00_00_00_01, 32'h00_00_00_01); // Replace with actual expected value

        // Test case 3: all_bytes_distinct
        test_mix_columns(32'h01_23_45_67, 32'h67_01_23_45); // Replace with actual expected value

        // If all tests pass
        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        $finish;
    end

endmodule
