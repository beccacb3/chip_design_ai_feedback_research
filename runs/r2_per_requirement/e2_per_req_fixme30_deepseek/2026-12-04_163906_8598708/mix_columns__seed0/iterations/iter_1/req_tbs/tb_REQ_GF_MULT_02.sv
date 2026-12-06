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
    
    // Test task for a single byte using encryption path
    // For input {0,0,0,test_byte}:
    // enc_out[3] = 3*0 ^ 0 ^ 0 ^ 2*test_byte = 2*test_byte
    task automatic check_mult_02(input [7:0] test_byte, input string scenario);
        logic [7:0] expected;
        logic [7:0] actual;
        
        // Drive input with test byte in position 3 (MSB byte)
        mix_in = {8'h00, 8'h00, 8'h00, test_byte};
        #10; // Allow combinational logic to settle
        
        expected = model_aes_mult_02(test_byte);
        actual = mix_out_enc[31:24]; // enc_out[3]
        
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario: input=0x%02h, expected=0x%02h, got=0x%02h", 
                   scenario, test_byte, expected, actual);
        end
        
        // Also verify using position 0 (LSB byte)
        // For input {test_byte,0,0,0}:
        // enc_out[0] = 2*test_byte ^ 3*0 ^ 0 ^ 0 = 2*test_byte
        mix_in = {test_byte, 8'h00, 8'h00, 8'h00};
        #10;
        
        actual = mix_out_enc[7:0]; // enc_out[0]
        
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02 mismatch for %s scenario (pos0): input=0x%02h, expected=0x%02h, got=0x%02h", 
                   scenario, test_byte, expected, actual);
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
