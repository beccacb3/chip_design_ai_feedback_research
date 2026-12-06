`timescale 1ns/1ps

module tb_REQ_GF_MULT_02;
    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;
    
    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );
    
    // Testbench local function to model aes_mult_02
    function automatic [7:0] model_aes_mult_02(input [7:0] byte_in);
        logic [8:0] shifted;
        shifted = byte_in << 1;
        if (byte_in[7])
            return shifted[7:0] ^ 8'h1b;
        else
            return shifted[7:0];
    endfunction
    
    // Test task for a single byte
    task automatic check_mult_02(input [7:0] test_byte, input string scenario);
        logic [7:0] expected;
        logic [31:0] test_input;
        logic [31:0] actual_enc;
        
        // Build test input: place byte in all 4 positions to verify all bytes
        test_input = {test_byte, test_byte, test_byte, test_byte};
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Check each byte position in mix_out_enc
        expected = model_aes_mult_02(test_byte);
        
        for (int i = 0; i < 4; i++) begin
            actual_enc = (mix_out_enc >> (8*i)) & 8'hFF;
            if (actual_enc !== expected) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte position %0d: expected %02h, got %02h", 
                       scenario, i, expected, actual_enc);
            end
        end
        
        // Also verify decryption output is consistent (should be different from enc for non-zero bytes)
        // This is a sanity check that decryption path also works
        if (test_byte != 8'h00) begin
            logic [31:0] dec_out;
            dec_out = mix_out_dec;
            // Just verify dec output is not equal to enc output for non-zero inputs
            if (dec_out == mix_out_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: decryption output should differ from encryption for non-zero input", scenario);
            end
        end
    endtask
    
    initial begin
        // Test 1: operand_msb_clear - MSB is 0
        // Test various values with MSB clear
        check_mult_02(8'h00, "operand_msb_clear");
        check_mult_02(8'h01, "operand_msb_clear");
        check_mult_02(8'h0F, "operand_msb_clear");
        check_mult_02(8'h3C, "operand_msb_clear");
        check_mult_02(8'h55, "operand_msb_clear");
        check_mult_02(8'h7F, "operand_msb_clear");
        
        // Test 2: operand_msb_set - MSB is 1
        // Test various values with MSB set
        check_mult_02(8'h80, "operand_msb_set");
        check_mult_02(8'h81, "operand_msb_set");
        check_mult_02(8'h8F, "operand_msb_set");
        check_mult_02(8'hA5, "operand_msb_set");
        check_mult_02(8'hC3, "operand_msb_set");
        check_mult_02(8'hFF, "operand_msb_set");
        
        // Additional edge cases
        check_mult_02(8'h10, "operand_msb_clear"); // 0x10 -> 0x20
        check_mult_02(8'h40, "operand_msb_clear"); // 0x40 -> 0x80
        check_mult_02(8'hD4, "operand_msb_set");   // 0xD4 -> 0xB3 (AES test vector)
        check_mult_02(8'hBF, "operand_msb_set");   // 0xBF -> 0x65
        
        // All tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
