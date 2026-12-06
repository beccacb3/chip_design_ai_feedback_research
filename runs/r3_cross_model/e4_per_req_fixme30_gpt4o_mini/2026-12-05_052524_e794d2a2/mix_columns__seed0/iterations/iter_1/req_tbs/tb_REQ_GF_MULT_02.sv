module tb_REQ_GF_MULT_02;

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

    // Function to perform Galois Field multiplication by 2
    function [7:0] aes_mult_02(input [7:0] byte);
        begin
            aes_mult_02 = {byte[6:0], 1'b0}; // Left shift
            if (byte[7]) begin
                aes_mult_02 = aes_mult_02 ^ 8'h1b; // Conditional XOR with 0x1b
            end
        end
    endfunction

    // Task to check the output against expected value
    task check_output(input [31:0] expected_enc, input [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] Encryption output mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] Decryption output mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec);
        end
    endtask

    // Test scenarios
    initial begin
        // Test case 1: Operand MSB set (0xFF)
        mix_in = 32'hFFFFFFFF; // All bytes are 0xFF
        #10; // Wait for the DUT to process
        check_output(32'h1B1B1B1B, 32'hC6C6C6C6); // Expected outputs for encryption and decryption

        // Test case 2: Operand MSB clear (0x01)
        mix_in = 32'h01010101; // All bytes are 0x01
        #10; // Wait for the DUT to process
        check_output(32'h02020202, 32'h01010101); // Expected outputs for encryption and decryption

        // Test case 3: Mixed values
        mix_in = 32'hA0B0C0D0; // Mixed values
        #10; // Wait for the DUT to process
        check_output(32'hB0C0D0A0, 32'hD0A0B0C0); // Expected outputs for encryption and decryption

        // Test case 4: Zero input
        mix_in = 32'h00000000; // All bytes are 0x00
        #10; // Wait for the DUT to process
        check_output(32'h00000000, 32'h00000000); // Expected outputs for encryption and decryption

        // All tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
