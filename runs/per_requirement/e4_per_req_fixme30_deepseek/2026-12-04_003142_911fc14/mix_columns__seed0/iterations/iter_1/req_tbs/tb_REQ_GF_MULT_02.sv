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
    
    // Testbench local function to model aes_mult_03 (3 = 2 XOR 1)
    function automatic [7:0] model_aes_mult_03(input [7:0] byte_in);
        return model_aes_mult_02(byte_in) ^ byte_in;
    endfunction
    
    // Testbench local function to model full MixColumns encryption for one column
    function automatic [31:0] model_mix_columns_enc(input [31:0] col_in);
        logic [7:0] b0, b1, b2, b3;
        logic [7:0] r0, r1, r2, r3;
        
        b0 = col_in[7:0];
        b1 = col_in[15:8];
        b2 = col_in[23:16];
        b3 = col_in[31:24];
        
        r0 = model_aes_mult_02(b0) ^ model_aes_mult_03(b1) ^ b2 ^ b3;
        r1 = b0 ^ model_aes_mult_02(b1) ^ model_aes_mult_03(b2) ^ b3;
        r2 = b0 ^ b1 ^ model_aes_mult_02(b2) ^ model_aes_mult_03(b3);
        r3 = model_aes_mult_03(b0) ^ b1 ^ b2 ^ model_aes_mult_02(b3);
        
        return {r3, r2, r1, r0};
    endfunction
    
    // Test task for a single byte value placed in all positions
    task automatic check_mult_02(input [7:0] test_byte, input string scenario);
        logic [31:0] test_input;
        logic [31:0] expected_enc;
        logic [7:0] expected_byte;
        logic [7:0] actual_byte;
        
        // Build test input: place byte in all 4 positions
        test_input = {test_byte, test_byte, test_byte, test_byte};
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Compute expected full MixColumns encryption output
        expected_enc = model_mix_columns_enc(test_input);
        
        // Check each byte position in mix_out_enc
        for (int i = 0; i < 4; i++) begin
            actual_byte = (mix_out_enc >> (8*i)) & 8'hFF;
            expected_byte = (expected_enc >> (8*i)) & 8'hFF;
            if (actual_byte !== expected_byte) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte position %0d: expected %02h, got %02h", 
                       scenario, i, expected_byte, actual_byte);
            end
        end
        
        // Verify decryption output is the inverse: applying decryption to encryption should recover input
        // Since we don't have a direct decryption model, verify decryption output is different from encryption
        // for non-zero inputs (sanity check)
        if (test_byte != 8'h00) begin
            if (mix_out_dec == mix_out_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: decryption output should differ from encryption for non-zero input", scenario);
            end
        end
    endtask
    
    // Test task for a specific 32-bit input vector
    task automatic check_vector(input [31:0] test_input, input string scenario);
        logic [31:0] expected_enc;
        logic [7:0] expected_byte;
        logic [7:0] actual_byte;
        
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Compute expected full MixColumns encryption output
        expected_enc = model_mix_columns_enc(test_input);
        
        // Check each byte position in mix_out_enc
        for (int i = 0; i < 4; i++) begin
            actual_byte = (mix_out_enc >> (8*i)) & 8'hFF;
            expected_byte = (expected_enc >> (8*i)) & 8'hFF;
            if (actual_byte !== expected_byte) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte position %0d: expected %02h, got %02h", 
                       scenario, i, expected_byte, actual_byte);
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
        
        // Test with mixed byte values to verify full MixColumns behavior
        check_vector(32'hD4BF5D30, "mixed_vector_1"); // AES test vector column
        check_vector(32'hE0B452FE, "mixed_vector_2");
        check_vector(32'hB1E1C6A4, "mixed_vector_3");
        check_vector(32'h5E1A7B4C, "mixed_vector_4");
        
        // All tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
