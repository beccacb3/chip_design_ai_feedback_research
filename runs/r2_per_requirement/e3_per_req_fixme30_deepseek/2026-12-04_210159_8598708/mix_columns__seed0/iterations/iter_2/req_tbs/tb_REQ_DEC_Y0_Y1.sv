`timescale 1ns/1ps

module tb_REQ_DEC_Y0_Y1;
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
    
    // Helper function to extract byte
    function automatic logic [7:0] get_byte(input logic [31:0] word, input int index);
        case (index)
            0: get_byte = word[7:0];
            1: get_byte = word[15:8];
            2: get_byte = word[23:16];
            3: get_byte = word[31:24];
            default: get_byte = 8'h00;
        endcase
    endfunction
    
    // Helper function to compute aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        aes_mult_02 = (a << 1) ^ (a[7] ? 8'h1b : 8'h00);
    endfunction
    
    // Helper function to compute aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = aes_mult_02(a);
            aes_mult_04 = aes_mult_02(temp);
        end
    endfunction
    
    // Helper function to compute aes_mult_08 (multiplication by 8 in GF(2^8))
    function automatic logic [7:0] aes_mult_08(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = aes_mult_04(a);
            aes_mult_08 = aes_mult_02(temp);
        end
    endfunction
    
    // Helper function to compute aes_mult_09 (multiplication by 9 in GF(2^8))
    function automatic logic [7:0] aes_mult_09(input logic [7:0] a);
        aes_mult_09 = aes_mult_08(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_0b (multiplication by 11 in GF(2^8))
    function automatic logic [7:0] aes_mult_0b(input logic [7:0] a);
        aes_mult_0b = aes_mult_08(a) ^ aes_mult_02(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_0d (multiplication by 13 in GF(2^8))
    function automatic logic [7:0] aes_mult_0d(input logic [7:0] a);
        aes_mult_0d = aes_mult_08(a) ^ aes_mult_04(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_0e (multiplication by 14 in GF(2^8))
    function automatic logic [7:0] aes_mult_0e(input logic [7:0] a);
        aes_mult_0e = aes_mult_08(a) ^ aes_mult_04(a) ^ aes_mult_02(a);
    endfunction
    
    // Task to check decryption output using the DUT's actual transformation path
    task automatic check_dec_output(input logic [31:0] test_input, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] enc0, enc1, enc2, enc3;
        logic [7:0] y0, y1, y2;
        logic [7:0] expected_out0, expected_out1, expected_out2, expected_out3;
        logic [31:0] expected_out;
        
        begin
            // Extract input columns
            col0 = get_byte(test_input, 0);
            col1 = get_byte(test_input, 1);
            col2 = get_byte(test_input, 2);
            col3 = get_byte(test_input, 3);
            
            // Compute encryption output first (standard MixColumns)
            enc0 = aes_mult_02(col0) ^ aes_mult_02(col1) ^ col1 ^ col2 ^ col3;
            enc1 = col0 ^ aes_mult_02(col1) ^ aes_mult_02(col2) ^ col2 ^ col3;
            enc2 = col0 ^ col1 ^ aes_mult_02(col2) ^ aes_mult_02(col3) ^ col3;
            enc3 = aes_mult_02(col0) ^ col0 ^ col1 ^ col2 ^ aes_mult_02(col3);
            
            // Compute y[0] and y[1] as per specification
            y0 = aes_mult_04(enc2 ^ enc0);
            y1 = aes_mult_04(enc3 ^ enc1);
            y2 = aes_mult_02(y0 ^ y1);
            
            // Compute decryption output using the DUT's transformation path
            expected_out0 = enc0 ^ y0 ^ y2;
            expected_out1 = enc1 ^ y1 ^ y2;
            expected_out2 = enc2 ^ y0 ^ y2;
            expected_out3 = enc3 ^ y1 ^ y2;
            
            expected_out = {expected_out3, expected_out2, expected_out1, expected_out0};
            
            // Check full output
            if (mix_out_dec !== expected_out) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] %s: mix_out_dec mismatch. Expected 0x%08h, got 0x%08h", 
                       scenario, expected_out, mix_out_dec);
            end
            
            $display("INFO: [REQ_DEC_Y0_Y1] %s: mix_out_dec=0x%08h (expected 0x%08h)", 
                     scenario, mix_out_dec, expected_out);
        end
    endtask
    
    // Test procedure
    initial begin
        // Test 1: y0_input_nonzero (col2 ^ col0 != 0, col3 ^ col1 == 0)
        mix_in = 32'h00000001; // col0=0x01, col1=0x00, col2=0x00, col3=0x00
        #10;
        check_dec_output(mix_in, "y0_input_nonzero");
        
        // Test 2: y1_input_nonzero (col3 ^ col1 != 0, col2 ^ col0 == 0)
        mix_in = 32'h00010000; // col0=0x00, col1=0x00, col2=0x00, col3=0x01
        #10;
        check_dec_output(mix_in, "y1_input_nonzero");
        
        // Test 3: both_inputs_nonzero (both col2 ^ col0 != 0 and col3 ^ col1 != 0)
        mix_in = 32'h01010001; // col0=0x01, col1=0x01, col2=0x01, col3=0x01
        #10;
        check_dec_output(mix_in, "both_inputs_nonzero");
        
        // Additional edge cases
        // Test 4: All zeros (both inputs zero)
        mix_in = 32'h00000000;
        #10;
        check_dec_output(mix_in, "all_zero");
        
        // Test 5: Maximum values
        mix_in = 32'hFFFFFFFF;
        #10;
        check_dec_output(mix_in, "all_ones");
        
        // Test 6: Random pattern
        mix_in = 32'hA5C3E1F0;
        #10;
        check_dec_output(mix_in, "random_pattern");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end
    
endmodule
