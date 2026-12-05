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
    
    // Reference model for aes_mult_02
    function automatic [7:0] ref_aes_mult_02(input [7:0] x);
        logic [7:0] result;
        begin
            result = (x << 1) & 8'hFF;
            if (x[7]) result = result ^ 8'h1b;
            return result;
        end
    endfunction
    
    // Reference model for aes_mult_04
    function automatic [7:0] ref_aes_mult_04(input [7:0] x);
        logic [7:0] result;
        begin
            result = (x << 2) & 8'hFF;
            if (x[7]) result = result ^ 8'h1b;
            if (x[6]) result = result ^ 8'h36;
            return result;
        end
    endfunction
    
    // Task to check aes_mult_04 behavior through DUT
    task automatic check_mult_04(input [7:0] test_byte, input string scenario_name);
        logic [7:0] mult2, mult4, mult8, mult9, mult11, mult13, mult14, mult3;
        logic [31:0] expected_enc, expected_dec;
        logic [7:0] b0, b1, b2, b3;
        
        begin
            // Compute reference values
            mult2 = ref_aes_mult_02(test_byte);
            mult4 = ref_aes_mult_04(test_byte);
            mult8 = ref_aes_mult_02(mult4);
            mult9 = mult8 ^ test_byte;
            mult11 = mult8 ^ mult2 ^ test_byte;
            mult13 = mult8 ^ mult4 ^ test_byte;
            mult14 = mult8 ^ mult4 ^ mult2;
            mult3 = mult2 ^ test_byte;
            
            // Apply stimulus: place test_byte in position 0 (LSB)
            mix_in = {24'h000000, test_byte};
            #1;
            
            // Extract output bytes
            b0 = mix_out_dec[7:0];
            b1 = mix_out_dec[15:8];
            b2 = mix_out_dec[23:16];
            b3 = mix_out_dec[31:24];
            
            // Expected decryption output for input {0,0,0,test_byte}
            // AES inverse MixColumns: 
            // out[0] = 14*in[0] ^ 11*in[1] ^ 13*in[2] ^ 9*in[3]
            // out[1] = 9*in[0] ^ 14*in[1] ^ 11*in[2] ^ 13*in[3]
            // out[2] = 13*in[0] ^ 9*in[1] ^ 14*in[2] ^ 11*in[3]
            // out[3] = 11*in[0] ^ 13*in[1] ^ 9*in[2] ^ 14*in[3]
            // With in[0]=test_byte, in[1]=in[2]=in[3]=0:
            // out[0] = 14*test_byte, out[1] = 9*test_byte, 
            // out[2] = 13*test_byte, out[3] = 11*test_byte
            expected_dec = {mult11, mult13, mult9, mult14};
            
            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: decryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_dec, mix_out_dec);
            end
            
            // Expected encryption output for input {0,0,0,test_byte}
            // AES MixColumns: 
            // out[0] = 2*in[0] ^ 3*in[1] ^ in[2] ^ in[3]
            // out[1] = in[0] ^ 2*in[1] ^ 3*in[2] ^ in[3]
            // out[2] = in[0] ^ in[1] ^ 2*in[2] ^ 3*in[3]
            // out[3] = 3*in[0] ^ in[1] ^ in[2] ^ 2*in[3]
            // With in[0]=test_byte, in[1]=in[2]=in[3]=0:
            // out[0] = 2*test_byte, out[1] = test_byte, 
            // out[2] = test_byte, out[3] = 3*test_byte
            expected_enc = {mult3, test_byte, test_byte, mult2};
            
            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: encryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_enc, mix_out_enc);
            end
        end
    endtask
    
    initial begin
        // Test all scenarios for y0_upper_bits_00 (bits 7:6 = 00)
        check_mult_04(8'h00, "y0_upper_bits_00");
        check_mult_04(8'h01, "y0_upper_bits_00");
        check_mult_04(8'h0F, "y0_upper_bits_00");
        check_mult_04(8'h3F, "y0_upper_bits_00");
        
        // y0_upper_bits_01 (bits 7:6 = 01)
        check_mult_04(8'h40, "y0_upper_bits_01");
        check_mult_04(8'h41, "y0_upper_bits_01");
        check_mult_04(8'h4F, "y0_upper_bits_01");
        check_mult_04(8'h7F, "y0_upper_bits_01");
        
        // y0_upper_bits_10 (bits 7:6 = 10)
        check_mult_04(8'h80, "y0_upper_bits_10");
        check_mult_04(8'h81, "y0_upper_bits_10");
        check_mult_04(8'h8F, "y0_upper_bits_10");
        check_mult_04(8'hBF, "y0_upper_bits_10");
        
        // y0_upper_bits_11 (bits 7:6 = 11)
        check_mult_04(8'hC0, "y0_upper_bits_11");
        check_mult_04(8'hC1, "y0_upper_bits_11");
        check_mult_04(8'hCF, "y0_upper_bits_11");
        check_mult_04(8'hFF, "y0_upper_bits_11");
        
        // y1_upper_bits scenarios are covered by the same test bytes
        // since y1 uses the same aes_mult_04 function
        
        // Additional edge cases to ensure full coverage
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
