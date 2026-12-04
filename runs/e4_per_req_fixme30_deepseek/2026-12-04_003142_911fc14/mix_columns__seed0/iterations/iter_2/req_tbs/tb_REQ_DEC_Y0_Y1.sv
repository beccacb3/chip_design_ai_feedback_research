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
    
    // Helper function to compute aes_mult_09 (multiplication by 9 in GF(2^8))
    function automatic logic [7:0] aes_mult_09(input logic [7:0] a);
        return aes_mult_04(a) ^ aes_mult_02(a) ^ a;
    endfunction
    
    // Helper function to compute aes_mult_0b (multiplication by 11 in GF(2^8))
    function automatic logic [7:0] aes_mult_0b(input logic [7:0] a);
        return aes_mult_04(a) ^ aes_mult_02(a) ^ a ^ aes_mult_02(aes_mult_02(aes_mult_02(a)));
    endfunction
    
    // Helper function to compute aes_mult_0d (multiplication by 13 in GF(2^8))
    function automatic logic [7:0] aes_mult_0d(input logic [7:0] a);
        return aes_mult_04(a) ^ aes_mult_02(a) ^ a ^ aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Helper function to compute aes_mult_0e (multiplication by 14 in GF(2^8))
    function automatic logic [7:0] aes_mult_0e(input logic [7:0] a);
        return aes_mult_04(a) ^ aes_mult_02(a) ^ aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Task to check decryption output against expected inverse MixColumns
    task automatic check_dec_output(input logic [31:0] test_input, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] expected_dec_byte0, expected_dec_byte1, expected_dec_byte2, expected_dec_byte3;
        
        // Extract columns
        col0 = test_input[7:0];
        col1 = test_input[15:8];
        col2 = test_input[23:16];
        col3 = test_input[31:24];
        
        // Compute expected decryption output using standard AES inverse MixColumns
        expected_dec_byte0 = aes_mult_0e(col0) ^ aes_mult_0b(col1) ^ aes_mult_0d(col2) ^ aes_mult_09(col3);
        expected_dec_byte1 = aes_mult_09(col0) ^ aes_mult_0e(col1) ^ aes_mult_0b(col2) ^ aes_mult_0d(col3);
        expected_dec_byte2 = aes_mult_0d(col0) ^ aes_mult_09(col1) ^ aes_mult_0e(col2) ^ aes_mult_0b(col3);
        expected_dec_byte3 = aes_mult_0b(col0) ^ aes_mult_0d(col1) ^ aes_mult_09(col2) ^ aes_mult_0e(col3);
        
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
        
        $display("INFO: [REQ_DEC_Y0_Y1] Scenario %s passed", scenario);
    endtask
    
    initial begin
        // Test scenario 1: y0_input_nonzero (col2 ^ col0 != 0, col3 ^ col1 = 0)
        mix_in = 32'h00000001; // col0=0x01, col1=0x00, col2=0x00, col3=0x00
        #1;
        check_dec_output(mix_in, "y0_input_nonzero");
        
        // Test scenario 2: y1_input_nonzero (col3 ^ col1 != 0, col2 ^ col0 = 0)
        mix_in = 32'h00010000; // col0=0x00, col1=0x00, col2=0x00, col3=0x01
        #1;
        check_dec_output(mix_in, "y1_input_nonzero");
        
        // Test scenario 3: both_inputs_nonzero (both col2 ^ col0 != 0 and col3 ^ col1 != 0)
        mix_in = 32'h01020003; // col0=0x03, col1=0x00, col2=0x02, col3=0x01
        #1;
        check_dec_output(mix_in, "both_inputs_nonzero");
        
        // Additional edge cases
        // Test with all bytes non-zero
        mix_in = 32'hA5B6C7D8;
        #1;
        check_dec_output(mix_in, "all_bytes_nonzero");
        
        // Test with maximum values
        mix_in = 32'hFFFFFFFF;
        #1;
        check_dec_output(mix_in, "max_values");
        
        // Test with zero input
        mix_in = 32'h00000000;
        #1;
        check_dec_output(mix_in, "zero_input");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end

endmodule
