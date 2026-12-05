`timescale 1ns/1ps

module tb_REQ_GF_MULT_02;
    // DUT interface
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
        logic [7:0] actual;
        
        // Drive input with test byte in all positions
        mix_in = {test_byte, test_byte, test_byte, test_byte};
        #1; // Let combinational logic settle
        
        // Check each byte position of mix_out_enc
        // For encryption: out[0] = 2*in[0] ^ 3*in[1] ^ in[2] ^ in[3]
        // Since all bytes are same, out[0] = 2*test ^ 3*test ^ test ^ test = 2*test ^ test = 3*test
        // But we're testing aes_mult_02 specifically, so we need to verify the function behavior
        // through the module's internal usage
        
        // The module uses aes_mult_02 in the encryption path
        // For a column where all bytes are equal: 
        // enc_out[0] = 2*a ^ 3*a ^ a ^ a = 2*a ^ a = 3*a
        // enc_out[1] = a ^ 2*a ^ 3*a ^ a = 2*a ^ a = 3*a
        // enc_out[2] = a ^ a ^ 2*a ^ 3*a = 2*a ^ a = 3*a
        // enc_out[3] = 3*a ^ a ^ a ^ 2*a = 2*a ^ a = 3*a
        
        // To isolate aes_mult_02, we can use specific input patterns
        // For example, with input {0, 0, 0, test_byte}:
        // enc_out[0] = 2*0 ^ 3*0 ^ 0 ^ test = test
        // enc_out[1] = 0 ^ 2*0 ^ 3*0 ^ test = test
        // enc_out[2] = 0 ^ 0 ^ 2*0 ^ 3*test = 3*test
        // enc_out[3] = 3*0 ^ 0 ^ 0 ^ 2*test = 2*test
        
        // So we can extract aes_mult_02 result from enc_out[3] when input is {0,0,0,test}
        mix_in = {8'h00, 8'h00, 8'h00, test_byte};
        #1;
        
        expected = model_aes_mult_02(test_byte);
        actual = mix_out_enc[31:24]; // enc_out[3]
        
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario: input=0x%02h, expected=0x%02h, got=0x%02h", 
                   scenario, test_byte, expected, actual);
        end
        
        // Also verify decryption path uses aes_mult_02 correctly
        // For decryption with input {0,0,0,test}:
        // The decryption output should eventually return the original value
        // But we're specifically testing aes_mult_02, so we check the encryption path
    endtask
    
    initial begin
        // Test operand_msb_clear scenario
        // Test bytes with MSB clear (0x00 to 0x7F)
        check_mult_02(8'h00, "operand_msb_clear");
        check_mult_02(8'h01, "operand_msb_clear");
        check_mult_02(8'h0F, "operand_msb_clear");
        check_mult_02(8'h10, "operand_msb_clear");
        check_mult_02(8'h3C, "operand_msb_clear");
        check_mult_02(8'h55, "operand_msb_clear");
        check_mult_02(8'h7F, "operand_msb_clear");
        
        // Test operand_msb_set scenario
        // Test bytes with MSB set (0x80 to 0xFF)
        check_mult_02(8'h80, "operand_msb_set");
        check_mult_02(8'h81, "operand_msb_set");
        check_mult_02(8'h8F, "operand_msb_set");
        check_mult_02(8'hA5, "operand_msb_set");
        check_mult_02(8'hC3, "operand_msb_set");
        check_mult_02(8'hF0, "operand_msb_set");
        check_mult_02(8'hFF, "operand_msb_set");
        
        // Additional edge cases
        check_mult_02(8'h57, "operand_msb_clear"); // 0x57 * 2 = 0xAE (no reduction)
        check_mult_02(8'h80, "operand_msb_set");   // 0x80 * 2 = 0x1B (with reduction)
        check_mult_02(8'hD4, "operand_msb_set");   // 0xD4 * 2 = 0xB3 (with reduction)
        
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
