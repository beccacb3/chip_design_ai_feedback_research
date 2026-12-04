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
    
    // Helper function to compute aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        return (a << 1) ^ (a[7] ? 8'h1b : 8'h00);
    endfunction
    
    // Helper function to compute aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        temp = aes_mult_02(a);
        return aes_mult_02(temp);
    endfunction
    
    // Task to check y0 and y1 values
    task automatic check_y0_y1(input logic [31:0] test_input, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] expected_y0, expected_y1;
        logic [7:0] y0_y1_xor;
        logic [7:0] y0_y1_xor_2;
        logic [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        logic [7:0] enc_byte0, enc_byte1, enc_byte2, enc_byte3;
        
        // Extract columns
        col0 = test_input[7:0];
        col1 = test_input[15:8];
        col2 = test_input[23:16];
        col3 = test_input[31:24];
        
        // Compute expected y0 and y1 per specification
        expected_y0 = aes_mult_04(col2 ^ col0);
        expected_y1 = aes_mult_04(col3 ^ col1);
        
        // Compute expected decryption output using the formula
        // mix_out_dec[byte] = mix_out_enc[byte] ^ y0 ^ y1 ^ aes_mult_02(y0 ^ y1)
        y0_y1_xor = expected_y0 ^ expected_y1;
        y0_y1_xor_2 = aes_mult_02(y0_y1_xor);
        
        enc_byte0 = mix_out_enc[7:0];
        enc_byte1 = mix_out_enc[15:8];
        enc_byte2 = mix_out_enc[23:16];
        enc_byte3 = mix_out_enc[31:24];
        
        expected_dec_byte0 = enc_byte0 ^ expected_y0 ^ expected_y1 ^ y0_y1_xor_2;
        expected_dec_byte1 = enc_byte1 ^ expected_y0 ^ expected_y1 ^ y0_y1_xor_2;
        expected_dec_byte2 = enc_byte2 ^ expected_y0 ^ expected_y1 ^ y0_y1_xor_2;
        expected_dec_byte3 = enc_byte3 ^ expected_y0 ^ expected_y1 ^ y0_y1_xor_2;
        
        // Check decryption output matches expected values
        if (mix_out_dec[7:0] !== expected_dec_byte0) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Byte0 mismatch in scenario %s: expected 0x%02h, got 0x%02h", 
                   scenario, expected_dec_byte0, mix_out_dec[7:0]);
        end
        if (mix_out_dec[15:8] !== expected_dec_byte1) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Byte1 mismatch in scenario %s: expected 0x%02h, got 0x%02h", 
                   scenario, expected_dec_byte1, mix_out_dec[15:8]);
        end
        if (mix_out_dec[23:16] !== expected_dec_byte2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Byte2 mismatch in scenario %s: expected 0x%02h, got 0x%02h", 
                   scenario, expected_dec_byte2, mix_out_dec[23:16]);
        end
        if (mix_out_dec[31:24] !== expected_dec_byte3) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Byte3 mismatch in scenario %s: expected 0x%02h, got 0x%02h", 
                   scenario, expected_dec_byte3, mix_out_dec[31:24]);
        end
        
        $display("INFO: [REQ_DEC_Y0_Y1] Scenario %s passed: y0=0x%02h, y1=0x%02h", 
                 scenario, expected_y0, expected_y1);
    endtask
    
    initial begin
        // Test scenario 1: y0_input_nonzero (col2 ^ col0 != 0, col3 ^ col1 = 0)
        mix_in = 32'h00000001; // col0=0x01, col1=0x00, col2=0x00, col3=0x00
        #1;
        check_y0_y1(mix_in, "y0_input_nonzero");
        
        // Test scenario 2: y1_input_nonzero (col3 ^ col1 != 0, col2 ^ col0 = 0)
        mix_in = 32'h00010000; // col0=0x00, col1=0x00, col2=0x00, col3=0x01
        #1;
        check_y0_y1(mix_in, "y1_input_nonzero");
        
        // Test scenario 3: both_inputs_nonzero (both col2 ^ col0 != 0 and col3 ^ col1 != 0)
        mix_in = 32'h01020003; // col0=0x03, col1=0x00, col2=0x02, col3=0x01
        #1;
        check_y0_y1(mix_in, "both_inputs_nonzero");
        
        // Additional edge cases
        // Test with all bytes non-zero
        mix_in = 32'hA5B6C7D8;
        #1;
        check_y0_y1(mix_in, "all_bytes_nonzero");
        
        // Test with maximum values
        mix_in = 32'hFFFFFFFF;
        #1;
        check_y0_y1(mix_in, "max_values");
        
        // Test with zero input
        mix_in = 32'h00000000;
        #1;
        check_y0_y1(mix_in, "zero_input");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
