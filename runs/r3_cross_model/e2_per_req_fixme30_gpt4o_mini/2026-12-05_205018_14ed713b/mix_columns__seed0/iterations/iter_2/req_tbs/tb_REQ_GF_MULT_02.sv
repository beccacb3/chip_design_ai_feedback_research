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

    // Task to check the Galois Field multiplication by 2
    task check_aes_mult_02(input logic [7:0] operand, input logic [7:0] expected);
        logic [7:0] result;
        begin
            // Assign the input to the DUT
            mix_in = {24'b0, operand}; // Only the lower 8 bits are relevant

            // Wait for the DUT to process
            #1;

            // Extract the result from the output
            result = mix_out_enc[7:0];

            // Check the result against the expected value
            if (result !== expected) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] Expected %h, got %h for operand %h", expected, result, operand);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: operand_msb_set (0xFF)
        check_aes_mult_02(8'hFF, 8'h1B); // 0xFF * 2 = 0xFE, then XOR with 0x1B

        // Test case 2: operand_msb_clear (0x7F)
        check_aes_mult_02(8'h7F, 8'hFE); // 0x7F * 2 = 0xFE

        // Test case 3: operand_msb_clear (0x00)
        check_aes_mult_02(8'h00, 8'h00); // 0x00 * 2 = 0x00

        // Test case 4: operand_msb_set (0x80)
        check_aes_mult_02(8'h80, 8'h1B); // 0x80 * 2 = 0x00, then XOR with 0x1B

        // Test case 5: operand_msb_clear (0x01)
        check_aes_mult_02(8'h01, 8'h02); // 0x01 * 2 = 0x02

        // Test case 6: operand_msb_clear (0x02)
        check_aes_mult_02(8'h02, 8'h04); // 0x02 * 2 = 0x04

        // Test case 7: operand_msb_set (0xC3)
        check_aes_mult_02(8'hC3, 8'h8D); // 0xC3 * 2 = 0x86, then XOR with 0x1B

        // Test case 8: operand_msb_set (0xA5)
        check_aes_mult_02(8'hA5, 8'h4A); // 0xA5 * 2 = 0x4A

        // If all checks pass
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
