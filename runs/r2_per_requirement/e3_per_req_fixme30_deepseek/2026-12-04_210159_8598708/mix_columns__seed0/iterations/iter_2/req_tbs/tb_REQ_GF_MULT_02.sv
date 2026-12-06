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
    
    // Testbench local function to model aes_mult_02 per AES specification
    function automatic [7:0] model_aes_mult_02(input [7:0] byte_in);
        logic [8:0] shifted;
        begin
            shifted = byte_in << 1;
            if (byte_in[7])
                model_aes_mult_02 = shifted[7:0] ^ 8'h1b;
            else
                model_aes_mult_02 = shifted[7:0];
        end
    endfunction
    
    // Test task to verify aes_mult_02 behavior through DUT outputs
    task check_aes_mult_02(input [7:0] test_byte, input string scenario);
        logic [7:0] expected_enc_byte0;
        logic [7:0] expected_enc_byte1;
        logic [7:0] expected_enc_byte2;
        logic [7:0] expected_enc_byte3;
        logic [7:0] expected_dec_byte0;
        logic [7:0] expected_dec_byte1;
        logic [7:0] expected_dec_byte2;
        logic [7:0] expected_dec_byte3;
        logic [7:0] mult_2_result;
        logic [7:0] mult_3_result;
        
        begin
            // Test 1: All bytes same - verify MixColumns with identical bytes
            mix_in = {test_byte, test_byte, test_byte, test_byte};
            #1;
            
            // For encryption with all same bytes:
            // mix_out_enc[7:0] = 2*col[0] ^ 3*col[1] ^ col[2] ^ col[3]
            // = 2*byte ^ 3*byte ^ byte ^ byte = byte (since 2*byte ^ 3*byte = byte)
            expected_enc_byte0 = test_byte;
            expected_enc_byte1 = test_byte;
            expected_enc_byte2 = test_byte;
            expected_enc_byte3 = test_byte;
            
            // For decryption with all same bytes, inverse also yields same byte
            expected_dec_byte0 = test_byte;
            expected_dec_byte1 = test_byte;
            expected_dec_byte2 = test_byte;
            expected_dec_byte3 = test_byte;
            
            // Check encryption output
            if (mix_out_enc[7:0] !== expected_enc_byte0) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: enc byte0 mismatch. Expected %02h, got %02h", 
                       scenario, expected_enc_byte0, mix_out_enc[7:0]);
            end
            if (mix_out_enc[15:8] !== expected_enc_byte1) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: enc byte1 mismatch. Expected %02h, got %02h", 
                       scenario, expected_enc_byte1, mix_out_enc[15:8]);
            end
            if (mix_out_enc[23:16] !== expected_enc_byte2) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: enc byte2 mismatch. Expected %02h, got %02h", 
                       scenario, expected_enc_byte2, mix_out_enc[23:16]);
            end
            if (mix_out_enc[31:24] !== expected_enc_byte3) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: enc byte3 mismatch. Expected %02h, got %02h", 
                       scenario, expected_enc_byte3, mix_out_enc[31:24]);
            end
            
            // Check decryption output
            if (mix_out_dec[7:0] !== expected_dec_byte0) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: dec byte0 mismatch. Expected %02h, got %02h", 
                       scenario, expected_dec_byte0, mix_out_dec[7:0]);
            end
            if (mix_out_dec[15:8] !== expected_dec_byte1) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: dec byte1 mismatch. Expected %02h, got %02h", 
                       scenario, expected_dec_byte1, mix_out_dec[15:8]);
            end
            if (mix_out_dec[23:16] !== expected_dec_byte2) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: dec byte2 mismatch. Expected %02h, got %02h", 
                       scenario, expected_dec_byte2, mix_out_dec[23:16]);
            end
            if (mix_out_dec[31:24] !== expected_dec_byte3) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: dec byte3 mismatch. Expected %02h, got %02h", 
                       scenario, expected_dec_byte3, mix_out_dec[31:24]);
            end
            
            // Test 2: Isolated aes_mult_02 test
            // Use {test_byte, 0, 0, 0} so that:
            // mix_out_enc[7:0] = 2*test_byte ^ 3*0 ^ 0 ^ 0 = 2*test_byte (isolates aes_mult_02)
            // mix_out_enc[15:8] = test_byte ^ 2*0 ^ 3*0 ^ 0 = test_byte
            // mix_out_enc[23:16] = test_byte ^ 0 ^ 2*0 ^ 3*0 = test_byte
            // mix_out_enc[31:24] = 3*test_byte ^ 0 ^ 0 ^ 2*0 = 3*test_byte
            mix_in = {test_byte, 8'h00, 8'h00, 8'h00};
            #1;
            
            // Compute expected values using AES specification
            mult_2_result = model_aes_mult_02(test_byte);
            mult_3_result = mult_2_result ^ test_byte;  // 3*byte = 2*byte ^ byte
            
            expected_enc_byte0 = mult_2_result;  // 2*test_byte
            expected_enc_byte1 = test_byte;
            expected_enc_byte2 = test_byte;
            expected_enc_byte3 = mult_3_result;  // 3*test_byte
            
            // Check encryption output for isolated test
            if (mix_out_enc[7:0] !== expected_enc_byte0) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: aes_mult_02 result mismatch. Expected %02h, got %02h", 
                       scenario, expected_enc_byte0, mix_out_enc[7:0]);
            end
            if (mix_out_enc[15:8] !== expected_enc_byte1) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte1 mismatch in isolated test. Expected %02h, got %02h", 
                       scenario, expected_enc_byte1, mix_out_enc[15:8]);
            end
            if (mix_out_enc[23:16] !== expected_enc_byte2) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte2 mismatch in isolated test. Expected %02h, got %02h", 
                       scenario, expected_enc_byte2, mix_out_enc[23:16]);
            end
            if (mix_out_enc[31:24] !== expected_enc_byte3) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte3 mismatch in isolated test. Expected %02h, got %02h", 
                       scenario, expected_enc_byte3, mix_out_enc[31:24]);
            end
        end
    endtask
    
    initial begin
        // Test scenario: operand_msb_set (MSB = 1)
        // Test with 0x80 (MSB set, no overflow after shift)
        check_aes_mult_02(8'h80, "operand_msb_set");
        
        // Test with 0xFF (MSB set, overflow after shift)
        check_aes_mult_02(8'hFF, "operand_msb_set");
        
        // Test with 0x8F (MSB set, mixed bits)
        check_aes_mult_02(8'h8F, "operand_msb_set");
        
        // Test with 0xD4 (typical AES value with MSB set)
        check_aes_mult_02(8'hD4, "operand_msb_set");
        
        // Test with 0xC0 (MSB set, will overflow after shift)
        check_aes_mult_02(8'hC0, "operand_msb_set");
        
        // Test with 0xE0 (MSB set, will overflow after shift)
        check_aes_mult_02(8'hE0, "operand_msb_set");
        
        // Test with 0xF0 (MSB set, will overflow after shift)
        check_aes_mult_02(8'hF0, "operand_msb_set");
        
        // Test with 0xF8 (MSB set, will overflow after shift)
        check_aes_mult_02(8'hF8, "operand_msb_set");
        
        // Test with 0xFC (MSB set, will overflow after shift)
        check_aes_mult_02(8'hFC, "operand_msb_set");
        
        // Test with 0xFE (MSB set, will overflow after shift)
        check_aes_mult_02(8'hFE, "operand_msb_set");
        
        // Test scenario: operand_msb_clear (MSB = 0)
        // Test with 0x00 (all zeros)
        check_aes_mult_02(8'h00, "operand_msb_clear");
        
        // Test with 0x01 (MSB clear, no overflow)
        check_aes_mult_02(8'h01, "operand_msb_clear");
        
        // Test with 0x7F (MSB clear, all lower bits set)
        check_aes_mult_02(8'h7F, "operand_msb_clear");
        
        // Test with 0x3B (typical AES value with MSB clear)
        check_aes_mult_02(8'h3B, "operand_msb_clear");
        
        // Test with 0x55 (alternating bits, MSB clear)
        check_aes_mult_02(8'h55, "operand_msb_clear");
        
        // Test with 0x40 (MSB clear, bit 6 set - will overflow after shift)
        check_aes_mult_02(8'h40, "operand_msb_clear");
        
        // Test with 0x20 (MSB clear, bit 5 set - will overflow after shift)
        check_aes_mult_02(8'h20, "operand_msb_clear");
        
        // Test with 0x10 (MSB clear, bit 4 set - will overflow after shift)
        check_aes_mult_02(8'h10, "operand_msb_clear");
        
        // Test with 0x08 (MSB clear, bit 3 set - will overflow after shift)
        check_aes_mult_02(8'h08, "operand_msb_clear");
        
        // Test with 0x04 (MSB clear, bit 2 set - will overflow after shift)
        check_aes_mult_02(8'h04, "operand_msb_clear");
        
        // Test with 0x02 (MSB clear, bit 1 set - will overflow after shift)
        check_aes_mult_02(8'h02, "operand_msb_clear");
        
        // All tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
