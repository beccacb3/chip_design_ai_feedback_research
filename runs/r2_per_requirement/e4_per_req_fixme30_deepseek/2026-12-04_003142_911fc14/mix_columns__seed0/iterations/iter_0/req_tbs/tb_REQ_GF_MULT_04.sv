`timescale 1ns/1ps

module tb_REQ_GF_MULT_04;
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
    
    // Reference model for aes_mult_04
    function automatic [7:0] ref_aes_mult_04(input [7:0] x);
        logic [7:0] y0, y1;
        logic [7:0] result;
        begin
            y0 = {x[5:0], 2'b00};
            y1 = {x[7:6], 6'b000000};
            
            case ({x[7], x[6]})
                2'b00: result = y0;
                2'b01: result = y0 ^ 8'h1b;
                2'b10: result = y0 ^ 8'h36;
                2'b11: result = y0 ^ 8'h1b ^ 8'h36;
            endcase
            
            // Also handle the case where y1 has bits that need reduction
            // The actual AES mult by 4: (x << 2) ^ ((x & 0x80) ? 0x1b : 0) ^ ((x & 0x40) ? 0x36 : 0)
            // But we need to be careful: the shift can produce bits beyond 8 bits
            // The correct implementation: 
            // y0 = x << 2 (8-bit)
            // if (x[7]) y0 ^= 0x1b
            // if (x[6]) y0 ^= 0x36
            // This is what the spec describes
            result = (x << 2) & 8'hFF;
            if (x[7]) result = result ^ 8'h1b;
            if (x[6]) result = result ^ 8'h36;
            return result;
        end
    endfunction
    
    // Test scenario names
    typedef enum {
        Y0_UPPER_BITS_00,
        Y0_UPPER_BITS_01,
        Y0_UPPER_BITS_10,
        Y0_UPPER_BITS_11,
        Y1_UPPER_BITS_00,
        Y1_UPPER_BITS_01,
        Y1_UPPER_BITS_10,
        Y1_UPPER_BITS_11
    } scenario_t;
    
    // Task to check aes_mult_04 behavior through DUT
    task automatic check_mult_04(input [7:0] test_byte, input string scenario_name);
        logic [7:0] expected_enc_byte0, expected_enc_byte1, expected_enc_byte2, expected_enc_byte3;
        logic [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        logic [31:0] expected_enc, expected_dec;
        
        begin
            // Set input with test byte in position 0 (LSB)
            mix_in = {24'h000000, test_byte};
            #1;
            
            // For encryption, byte0 = 2*col0 ^ 3*col1 ^ col2 ^ col3
            // With col1=col2=col3=0, byte0 = 2*col0
            // We need to verify aes_mult_04 indirectly through decryption
            // For decryption: byte0 = 14*col0 ^ 11*col1 ^ 13*col2 ^ 9*col3
            // With col1=col2=col3=0, byte0 = 14*col0
            // 14*col0 = 2*(2*(2*col0 ^ col0)) ^ col0 ... complex
            
            // Instead, we'll verify aes_mult_04 by checking the decryption output
            // For decryption with only col0 non-zero:
            // dec_byte0 = 14*col0 = (2*col0) ^ (4*col0) ^ (8*col0)
            // dec_byte1 = 9*col0 = (8*col0) ^ col0
            // dec_byte2 = 13*col0 = (8*col0) ^ (4*col0) ^ col0
            // dec_byte3 = 11*col0 = (8*col0) ^ (2*col0) ^ col0
            
            // We can extract aes_mult_04 from these relationships
            // 4*col0 = dec_byte0 ^ dec_byte1 ^ dec_byte2 ^ dec_byte3 ^ (2*col0)
            // But this is getting complex. Let's use a simpler approach:
            // We'll verify the full decryption output matches reference model
            
            // Reference decryption for single byte input
            // dec_byte0 = 14*col0
            // dec_byte1 = 9*col0
            // dec_byte2 = 13*col0
            // dec_byte3 = 11*col0
            
            // Compute using reference functions
            logic [7:0] mult2, mult4, mult8, mult9, mult11, mult13, mult14;
            mult2 = (test_byte << 1) ^ (test_byte[7] ? 8'h1b : 8'h00);
            mult4 = ref_aes_mult_04(test_byte);
            mult8 = (mult4 << 1) ^ (mult4[7] ? 8'h1b : 8'h00);
            mult9 = mult8 ^ test_byte;
            mult11 = mult8 ^ mult2 ^ test_byte;
            mult13 = mult8 ^ mult4 ^ test_byte;
            mult14 = mult8 ^ mult4 ^ mult2;
            
            expected_dec = {mult14, mult9, mult13, mult11};
            
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: decryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_dec, mix_out_dec);
            end
            
            // Also verify encryption output
            // enc_byte0 = 2*col0 ^ 3*col1 ^ col2 ^ col3 = 2*col0
            // enc_byte1 = col0 ^ 2*col1 ^ 3*col2 ^ col3 = col0
            // enc_byte2 = col0 ^ col1 ^ 2*col2 ^ 3*col3 = col0
            // enc_byte3 = 3*col0 ^ col1 ^ col2 ^ 2*col3 = 3*col0
            logic [7:0] mult3;
            mult3 = mult2 ^ test_byte;
            expected_enc = {mult3, test_byte, test_byte, mult2};
            
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: encryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_enc, mix_out_enc);
            end
        end
    endtask
    
    initial begin
        // Test all scenarios
        // y0_upper_bits_00: bits 7:6 = 00
        check_mult_04(8'h00, "y0_upper_bits_00");
        check_mult_04(8'h01, "y0_upper_bits_00");
        check_mult_04(8'h0F, "y0_upper_bits_00");
        check_mult_04(8'h3F, "y0_upper_bits_00");
        
        // y0_upper_bits_01: bits 7:6 = 01
        check_mult_04(8'h40, "y0_upper_bits_01");
        check_mult_04(8'h41, "y0_upper_bits_01");
        check_mult_04(8'h4F, "y0_upper_bits_01");
        check_mult_04(8'h7F, "y0_upper_bits_01");
        
        // y0_upper_bits_10: bits 7:6 = 10
        check_mult_04(8'h80, "y0_upper_bits_10");
        check_mult_04(8'h81, "y0_upper_bits_10");
        check_mult_04(8'h8F, "y0_upper_bits_10");
        check_mult_04(8'hBF, "y0_upper_bits_10");
        
        // y0_upper_bits_11: bits 7:6 = 11
        check_mult_04(8'hC0, "y0_upper_bits_11");
        check_mult_04(8'hC1, "y0_upper_bits_11");
        check_mult_04(8'hCF, "y0_upper_bits_11");
        check_mult_04(8'hFF, "y0_upper_bits_11");
        
        // y1_upper_bits_00: bits 7:6 = 00 (same as y0_upper_bits_00)
        // Already covered above
        
        // y1_upper_bits_01: bits 7:6 = 01
        // Already covered above
        
        // y1_upper_bits_10: bits 7:6 = 10
        // Already covered above
        
        // y1_upper_bits_11: bits 7:6 = 11
        // Already covered above
        
        // Additional edge cases
        check_mult_04(8'h10, "y0_upper_bits_00");
        check_mult_04(8'h20, "y0_upper_bits_00");
        check_mult_04(8'h50, "y0_upper_bits_01");
        check_mult_04(8'h60, "y0_upper_bits_01");
        check_mult_04(8'h90, "y0_upper_bits_10");
        check_mult_04(8'hA0, "y0_upper_bits_10");
        check_mult_04(8'hD0, "y0_upper_bits_11");
        check_mult_04(8'hE0, "y0_upper_bits_11");
        
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
