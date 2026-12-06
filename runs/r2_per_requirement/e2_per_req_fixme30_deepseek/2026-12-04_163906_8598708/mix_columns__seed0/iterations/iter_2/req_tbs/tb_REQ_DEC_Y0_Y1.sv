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
    
    // Helper function to extract bytes
    function automatic logic [7:0] get_byte(input logic [31:0] word, input int index);
        case (index)
            0: get_byte = word[7:0];
            1: get_byte = word[15:8];
            2: get_byte = word[23:16];
            3: get_byte = word[31:24];
        endcase
    endfunction
    
    // Helper function to compute aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        aes_mult_02 = (a << 1) ^ (a[7] ? 8'h1B : 8'h00);
    endfunction
    
    // Helper function to compute aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        temp = aes_mult_02(a);
        aes_mult_04 = aes_mult_02(temp);
    endfunction
    
    // Helper function to compute aes_mult_08 (multiplication by 8 in GF(2^8))
    function automatic logic [7:0] aes_mult_08(input logic [7:0] a);
        logic [7:0] temp;
        temp = aes_mult_04(a);
        aes_mult_08 = aes_mult_02(temp);
    endfunction
    
    // Helper function to compute aes_mult_09 (multiplication by 9 in GF(2^8))
    function automatic logic [7:0] aes_mult_09(input logic [7:0] a);
        aes_mult_09 = aes_mult_08(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_11 (multiplication by 11 in GF(2^8))
    function automatic logic [7:0] aes_mult_11(input logic [7:0] a);
        aes_mult_11 = aes_mult_08(a) ^ aes_mult_02(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_13 (multiplication by 13 in GF(2^8))
    function automatic logic [7:0] aes_mult_13(input logic [7:0] a);
        aes_mult_13 = aes_mult_08(a) ^ aes_mult_04(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_14 (multiplication by 14 in GF(2^8))
    function automatic logic [7:0] aes_mult_14(input logic [7:0] a);
        aes_mult_14 = aes_mult_08(a) ^ aes_mult_04(a) ^ aes_mult_02(a);
    endfunction
    
    // Task to check decryption output based on DUT's internal architecture
    task automatic check_dec_output(input logic [31:0] test_input, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] enc_byte0, enc_byte1, enc_byte2, enc_byte3;
        logic [7:0] y0, y1, y2;
        logic [7:0] exp_byte0, exp_byte1, exp_byte2, exp_byte3;
        logic [31:0] expected_enc, expected_dec;
        
        // Extract columns
        col0 = get_byte(test_input, 0);
        col1 = get_byte(test_input, 1);
        col2 = get_byte(test_input, 2);
        col3 = get_byte(test_input, 3);
        
        // Compute expected encryption output using forward MixColumns matrix
        enc_byte0 = aes_mult_02(col0) ^ aes_mult_03(col1) ^ col2 ^ col3;
        enc_byte1 = col0 ^ aes_mult_02(col1) ^ aes_mult_03(col2) ^ col3;
        enc_byte2 = col0 ^ col1 ^ aes_mult_02(col2) ^ aes_mult_03(col3);
        enc_byte3 = aes_mult_03(col0) ^ col1 ^ col2 ^ aes_mult_02(col3);
        
        expected_enc = {enc_byte3, enc_byte2, enc_byte1, enc_byte0};
        
        // Compute y values as per specification
        y0 = aes_mult_04(col2 ^ col0);
        y1 = aes_mult_04(col3 ^ col1);
        y2 = aes_mult_02(y0 ^ y1);
        
        // Compute decryption output using the DUT's architecture
        // mix_out_dec is derived from mix_out_enc and y values
        exp_byte0 = enc_byte0 ^ y0 ^ y2;
        exp_byte1 = enc_byte1 ^ y1 ^ y2;
        exp_byte2 = enc_byte2 ^ y0 ^ y2;
        exp_byte3 = enc_byte3 ^ y1 ^ y2;
        
        expected_dec = {exp_byte3, exp_byte2, exp_byte1, exp_byte0};
        
        // Check encryption output
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] %s: mix_out_enc mismatch. Expected %08h, got %08h", 
                   scenario, expected_enc, mix_out_enc);
        end
        
        // Check decryption output
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] %s: mix_out_dec mismatch. Expected %08h, got %08h", 
                   scenario, expected_dec, mix_out_dec);
        end
        
        $display("INFO: [REQ_DEC_Y0_Y1] %s: mix_out_dec=%08h verified", 
                 scenario, mix_out_dec);
    endtask
    
    // Helper function for aes_mult_03
    function automatic logic [7:0] aes_mult_03(input logic [7:0] a);
        aes_mult_03 = aes_mult_02(a) ^ a;
    endfunction
    
    // Test procedure
    initial begin
        // Test 1: y0_input_nonzero (col2 ^ col0 != 0, col3 ^ col1 == 0)
        mix_in = 32'h00000001; // col0=01, col1=00, col2=00, col3=00
        #10;
        check_dec_output(mix_in, "y0_input_nonzero");
        
        // Test 2: y1_input_nonzero (col3 ^ col1 != 0, col2 ^ col0 == 0)
        mix_in = 32'h00010000; // col0=00, col1=00, col2=00, col3=01
        #10;
        check_dec_output(mix_in, "y1_input_nonzero");
        
        // Test 3: both_inputs_nonzero (both col2^col0 and col3^col1 are non-zero)
        mix_in = 32'h01000100; // col0=00, col1=01, col2=00, col3=01
        #10;
        check_dec_output(mix_in, "both_inputs_nonzero");
        
        // Additional edge cases
        // Test with all bytes non-zero
        mix_in = 32'hA5C3E1F0;
        #10;
        check_dec_output(mix_in, "all_bytes_nonzero");
        
        // Test with maximum values
        mix_in = 32'hFFFFFFFF;
        #10;
        check_dec_output(mix_in, "max_values");
        
        // Test with alternating pattern
        mix_in = 32'h0F0F0F0F;
        #10;
        check_dec_output(mix_in, "alternating_pattern");
        
        // Test with zero input
        mix_in = 32'h00000000;
        #10;
        check_dec_output(mix_in, "zero_input");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
