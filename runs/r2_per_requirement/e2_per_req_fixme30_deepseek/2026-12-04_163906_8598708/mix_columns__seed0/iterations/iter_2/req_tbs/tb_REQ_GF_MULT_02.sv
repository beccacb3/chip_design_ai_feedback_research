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
    
    // Reference model for aes_mult_02 per AES specification
    function automatic [7:0] model_aes_mult_02(input [7:0] byte_in);
        logic [8:0] shifted;
        shifted = byte_in << 1;
        if (byte_in[7])
            return shifted[7:0] ^ 8'h1b;
        else
            return shifted[7:0];
    endfunction
    
    // Reference model for aes_mult_03 (3 = 2 ^ 1 in GF(2^8))
    function automatic [7:0] model_aes_mult_03(input [7:0] byte_in);
        return model_aes_mult_02(byte_in) ^ byte_in;
    endfunction
    
    // Reference model for full MixColumns encryption transformation
    // Input: col[3:0] where col[3] is MSB byte, col[0] is LSB byte
    // Output: enc_out[3:0] where enc_out[3] is MSB byte
    function automatic [31:0] model_mix_columns_enc(input [31:0] mix_in);
        logic [7:0] col [4];
        logic [7:0] enc_out [4];
        
        // Extract bytes
        col[0] = mix_in[7:0];
        col[1] = mix_in[15:8];
        col[2] = mix_in[23:16];
        col[3] = mix_in[31:24];
        
        // AES MixColumns encryption transformation
        enc_out[0] = model_aes_mult_02(col[0]) ^ model_aes_mult_03(col[1]) ^ col[2] ^ col[3];
        enc_out[1] = col[0] ^ model_aes_mult_02(col[1]) ^ model_aes_mult_03(col[2]) ^ col[3];
        enc_out[2] = col[0] ^ col[1] ^ model_aes_mult_02(col[2]) ^ model_aes_mult_03(col[3]);
        enc_out[3] = model_aes_mult_03(col[0]) ^ col[1] ^ col[2] ^ model_aes_mult_02(col[3]);
        
        return {enc_out[3], enc_out[2], enc_out[1], enc_out[0]};
    endfunction
    
    // Test task to verify aes_mult_02 through the full MixColumns encryption
    task automatic check_mult_02(input [7:0] test_byte, input string scenario);
        logic [31:0] expected_enc;
        logic [31:0] test_input;
        
        // Test with test_byte in each position to ensure all paths exercise aes_mult_02
        // Position 0 (LSB): enc_out[0] uses 2*col[0]
        test_input = {8'h00, 8'h00, 8'h00, test_byte};
        mix_in = test_input;
        #10;
        expected_enc = model_mix_columns_enc(test_input);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario (pos0): input=0x%08h, expected=0x%08h, got=0x%08h", 
                   scenario, test_input, expected_enc, mix_out_enc);
        end
        
        // Position 1: enc_out[1] uses 2*col[1]
        test_input = {8'h00, 8'h00, test_byte, 8'h00};
        mix_in = test_input;
        #10;
        expected_enc = model_mix_columns_enc(test_input);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario (pos1): input=0x%08h, expected=0x%08h, got=0x%08h", 
                   scenario, test_input, expected_enc, mix_out_enc);
        end
        
        // Position 2: enc_out[2] uses 2*col[2]
        test_input = {8'h00, test_byte, 8'h00, 8'h00};
        mix_in = test_input;
        #10;
        expected_enc = model_mix_columns_enc(test_input);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario (pos2): input=0x%08h, expected=0x%08h, got=0x%08h", 
                   scenario, test_input, expected_enc, mix_out_enc);
        end
        
        // Position 3 (MSB): enc_out[3] uses 2*col[3]
        test_input = {test_byte, 8'h00, 8'h00, 8'h00};
        mix_in = test_input;
        #10;
        expected_enc = model_mix_columns_enc(test_input);
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario (pos3): input=0x%08h, expected=0x%08h, got=0x%08h", 
                   scenario, test_input, expected_enc, mix_out_enc);
        end
    endtask
    
    initial begin
        // Test operand_msb_clear scenario (MSB = 0)
        // These should not trigger the reduction XOR
        check_mult_02(8'h00, "operand_msb_clear");
        check_mult_02(8'h01, "operand_msb_clear");
        check_mult_02(8'h0F, "operand_msb_clear");
        check_mult_02(8'h10, "operand_msb_clear");
        check_mult_02(8'h3C, "operand_msb_clear");
        check_mult_02(8'h55, "operand_msb_clear");
        check_mult_02(8'h7F, "operand_msb_clear");
        
        // Test operand_msb_set scenario (MSB = 1)
        // These should trigger the reduction XOR with 0x1b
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
