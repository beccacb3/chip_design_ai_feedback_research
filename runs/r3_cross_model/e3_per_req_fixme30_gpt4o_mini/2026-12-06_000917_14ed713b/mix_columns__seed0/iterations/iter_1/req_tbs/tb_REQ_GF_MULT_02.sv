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

    // Task to check Galois Field multiplication by 2
    task check_aes_mult_02(input logic [7:0] operand, input logic [7:0] expected);
        logic [7:0] result;
        begin
            // Assign the input to the DUT
            mix_in = {24'b0, operand}; // Only the lower 8 bits are relevant
            #1; // Wait for the DUT to process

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
        // Test case 1: operand_msb_set (e.g., operand = 0xFF)
        check_aes_mult_02(8'hFF, 8'hFE); // 0xFF * 2 = 0xFE, reduced by 0x1B gives 0x1B
        // Check reduction separately
        mix_in = {24'b0, 8'hFE}; // Set input to 0xFE
        #1; // Wait for the DUT to process
        if (mix_out_enc[7:0] !== 8'h1B) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] Expected reduction of 0xFE to be 0x1B, got %h", mix_out_enc[7:0]);
        end

        // Test case 2: operand_msb_clear (e.g., operand = 0x7F)
        check_aes_mult_02(8'h7F, 8'hFE); // 0x7F * 2 = 0xFE

        // Additional test cases
        check_aes_mult_02(8'h00, 8'h00); // 0x00 * 2 = 0x00
        check_aes_mult_02(8'h01, 8'h02); // 0x01 * 2 = 0x02
        check_aes_mult_02(8'h02, 8'h04); // 0x02 * 2 = 0x04
        check_aes_mult_02(8'h80, 8'h00); // 0x80 * 2 = 0x00, reduced by 0x1B gives 0x00

        // If all checks pass
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
