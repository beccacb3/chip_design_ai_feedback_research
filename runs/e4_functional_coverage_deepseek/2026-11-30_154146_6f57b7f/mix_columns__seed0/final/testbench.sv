module tb_mix_columns;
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
    
    // Helper functions for expected calculations
    function automatic logic [7:0] aes_mult_02(input logic [7:0] byte_in);
        logic [7:0] result;
        result = byte_in << 1;
        if (byte_in[7]) begin
            result = result ^ 8'h1b;
        end
        return result;
    endfunction
    
    function automatic logic [7:0] aes_mult_04(input logic [7:0] byte_in);
        logic [7:0] result;
        logic [7:0] shifted;
        shifted = byte_in << 2;
        result = shifted;
        if (byte_in[6]) begin
            result = result ^ 8'h1b;
        end
        if (byte_in[7]) begin
            result = result ^ 8'h36;
        end
        return result;
    endfunction
    
    // AES multiplication by 9, 11, 13, 14 for inverse MixColumns
    function automatic logic [7:0] aes_mult_09(input logic [7:0] byte_in);
        return aes_mult_02(aes_mult_02(aes_mult_02(byte_in))) ^ byte_in;
    endfunction
    
    function automatic logic [7:0] aes_mult_0b(input logic [7:0] byte_in);
        return aes_mult_02(aes_mult_02(aes_mult_02(byte_in))) ^ aes_mult_02(byte_in) ^ byte_in;
    endfunction
    
    function automatic logic [7:0] aes_mult_0d(input logic [7:0] byte_in);
        return aes_mult_02(aes_mult_02(aes_mult_02(byte_in))) ^ aes_mult_02(aes_mult_02(byte_in)) ^ byte_in;
    endfunction
    
    function automatic logic [7:0] aes_mult_0e(input logic [7:0] byte_in);
        return aes_mult_02(aes_mult_02(aes_mult_02(byte_in))) ^ aes_mult_02(aes_mult_02(byte_in)) ^ aes_mult_02(byte_in);
    endfunction
    
    // Expected encryption output calculation
    function automatic logic [31:0] expected_enc(input logic [31:0] input_val);
        logic [7:0] col [4];
        logic [7:0] sum_p [4];
        logic [7:0] out_bytes [4];
        logic [31:0] result;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = input_val[i*8 +: 8];
        end
        
        for (int j = 0; j < 4; j++) begin
            sum_p[j] = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) begin
                    sum_p[j] = sum_p[j] ^ col[k];
                end
            end
        end
        
        for (int j = 0; j < 4; j++) begin
            out_bytes[j] = aes_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
        end
        
        result = {out_bytes[3], out_bytes[2], out_bytes[1], out_bytes[0]};
        return result;
    endfunction
    
    // Expected decryption output calculation using standard AES inverse MixColumns
    function automatic logic [31:0] expected_dec(input logic [31:0] input_val);
        logic [7:0] col [4];
        logic [7:0] out_bytes [4];
        logic [31:0] result;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = input_val[i*8 +: 8];
        end
        
        out_bytes[0] = aes_mult_0e(col[0]) ^ aes_mult_0b(col[1]) ^ aes_mult_0d(col[2]) ^ aes_mult_09(col[3]);
        out_bytes[1] = aes_mult_09(col[0]) ^ aes_mult_0e(col[1]) ^ aes_mult_0b(col[2]) ^ aes_mult_0d(col[3]);
        out_bytes[2] = aes_mult_0d(col[0]) ^ aes_mult_09(col[1]) ^ aes_mult_0e(col[2]) ^ aes_mult_0b(col[3]);
        out_bytes[3] = aes_mult_0b(col[0]) ^ aes_mult_0d(col[1]) ^ aes_mult_09(col[2]) ^ aes_mult_0e(col[3]);
        
        result = {out_bytes[3], out_bytes[2], out_bytes[1], out_bytes[0]};
        return result;
    endfunction
    
    // Test task for checking encryption
    task automatic check_enc(input logic [31:0] test_input, input string test_name);
        logic [31:0] expected;
        expected = expected_enc(test_input);
        #1;
        if (mix_out_enc !== expected) begin
            $fatal(1, "FAIL [REQ_ENC_MIXCOLUMNS]: %s - enc mismatch: input=%h expected=%h got=%h", 
                   test_name, test_input, expected, mix_out_enc);
        end
    endtask
    
    // Test task for checking decryption
    task automatic check_dec(input logic [31:0] test_input, input string test_name);
        logic [31:0] expected;
        expected = expected_dec(test_input);
        #1;
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL [REQ_DEC_MIXCOLUMNS]: %s - dec mismatch: input=%h expected=%h got=%h", 
                   test_name, test_input, expected, mix_out_dec);
        end
    endtask
    
    // Test task for checking both outputs
    task automatic check_both(input logic [31:0] test_input, input string test_name);
        check_enc(test_input, test_name);
        check_dec(test_input, test_name);
    endtask
    
    // Test task for checking GF mult 04 through decryption path
    task automatic check_gf_mult_04(input logic [7:0] test_byte, input string test_name);
        logic [31:0] test_input;
        logic [31:0] expected;
        logic [7:0] col [4];
        logic [7:0] out_bytes [4];
        
        // Construct input where col[2] ^ col[0] = test_byte and col[3] ^ col[1] = 0
        col[0] = test_byte;
        col[1] = 8'h00;
        col[2] = 8'h00;
        col[3] = 8'h00;
        test_input = {col[3], col[2], col[1], col[0]};
        
        mix_in = test_input;
        #1;
        
        // Calculate expected decryption output using standard inverse MixColumns
        expected = expected_dec(test_input);
        
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: %s - dec mismatch: input=%h expected=%h got=%h", 
                   test_name, test_input, expected, mix_out_dec);
        end
    endtask
    
    initial begin
        logic [7:0] col [4];
        logic [7:0] expected_byte;
        logic [31:0] expected_val;
        
        $display("Starting MixColumns testbench...");
        
        // Test 1: Byte extraction - byte0 distinct [REQ_BYTE_EXTRACTION]
        mix_in = 32'h000000FF;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[7:0] !== expected_val[7:0]) begin
            $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte0 extraction test failed");
        end
        $display("PASS: byte0_distinct extraction");
        
        // Test 2: Byte extraction - byte3 distinct [REQ_BYTE_EXTRACTION]
        mix_in = 32'hFF000000;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[31:24] !== expected_val[31:24]) begin
            $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte3 extraction test failed");
        end
        $display("PASS: byte3_distinct extraction");
        
        // Test 3: Byte extraction - all bytes distinct [REQ_BYTE_EXTRACTION]
        mix_in = 32'h0F1E2D3C;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc !== expected_val) begin
            $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: all_bytes_distinct extraction test failed");
        end
        $display("PASS: all_bytes_distinct extraction");
        
        // Test 4: GF mult 02 - MSB set [REQ_GF_MULT_02]
        mix_in = 32'h80000000;
        #1;
        expected_byte = aes_mult_02(8'h80);
        if (mix_out_enc[31:24] !== expected_byte) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_set test failed");
        end
        $display("PASS: GF mult 02 MSB set");
        
        // Test 5: GF mult 02 - MSB clear [REQ_GF_MULT_02]
        mix_in = 32'h40000000;
        #1;
        expected_byte = aes_mult_02(8'h40);
        if (mix_out_enc[31:24] !== expected_byte) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_clear test failed");
        end
        $display("PASS: GF mult 02 MSB clear");
        
        // Test 6: GF mult 04 - various upper bits [REQ_GF_MULT_04]
        // Test y0 upper bits 00 (test_byte = 0x10)
        check_gf_mult_04(8'h10, "y0_upper_bits_00");
        $display("PASS: GF mult 04 y0_upper_bits_00");
        
        // Test y0 upper bits 01 (test_byte = 0x30)
        check_gf_mult_04(8'h30, "y0_upper_bits_01");
        $display("PASS: GF mult 04 y0_upper_bits_01");
        
        // Test y0 upper bits 10 (test_byte = 0x50)
        check_gf_mult_04(8'h50, "y0_upper_bits_10");
        $display("PASS: GF mult 04 y0_upper_bits_10");
        
        // Test y0 upper bits 11 (test_byte = 0x70)
        check_gf_mult_04(8'h70, "y0_upper_bits_11");
        $display("PASS: GF mult 04 y0_upper_bits_11");
        
        // Test y1 upper bits 00 (test_byte = 0x10, but through y1 path)
        mix_in = 32'h00001000;
        #1;
        expected_val = expected_dec(mix_in);
        if (mix_out_dec !== expected_val) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_00 test failed");
        end
        $display("PASS: GF mult 04 y1_upper_bits_00");
        
        // Test y1 upper bits 01
        mix_in = 32'h00003000;
        #1;
        expected_val = expected_dec(mix_in);
        if (mix_out_dec !== expected_val) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_01 test failed");
        end
        $display("PASS: GF mult 04 y1_upper_bits_01");
        
        // Test y1 upper bits 10
        mix_in = 32'h00005000;
        #1;
        expected_val = expected_dec(mix_in);
        if (mix_out_dec !== expected_val) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_10 test failed");
        end
        $display("PASS: GF mult 04 y1_upper_bits_10");
        
        // Test y1 upper bits 11
        mix_in = 32'h00007000;
        #1;
        expected_val = expected_dec(mix_in);
        if (mix_out_dec !== expected_val) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_11 test failed");
        end
        $display("PASS: GF mult 04 y1_upper_bits_11");
        
        // Test 7: Enc sum partial - sum_p0 nonzero [REQ_ENC_SUM_PARTIAL]
        mix_in = 32'h00000102;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[7:0] !== expected_val[7:0]) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_nonzero test failed");
        end
        $display("PASS: sum_p0_nonzero");
        
        // Test 8: Enc sum partial - sum_p0 zero [REQ_ENC_SUM_PARTIAL]
        mix_in = 32'h00000000;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[7:0] !== expected_val[7:0]) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_zero test failed");
        end
        $display("PASS: sum_p0_zero");
        
        // Test 9: Enc sum partial - sum_p3 nonzero [REQ_ENC_SUM_PARTIAL]
        mix_in = 32'h01020000;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[31:24] !== expected_val[31:24]) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_nonzero test failed");
        end
        $display("PASS: sum_p3_nonzero");
        
        // Test 10: Enc sum partial - sum_p3 zero [REQ_ENC_SUM_PARTIAL]
        mix_in = 32'h00000000;
        #1;
        expected_val = expected_enc(mix_in);
        if (mix_out_enc[31:24] !== expected_val[31:24]) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_zero test failed");
        end
        $display("PASS: sum_p3_zero");
        
        // Test 11: Enc MixColumns - byte0 input nonzero [REQ_ENC_MIXCOLUMNS]
        mix_in = 32'h000000A5;
        check_enc(mix_in, "byte0_input_nonzero");
        $display("PASS: enc byte0_input_nonzero");
        
        // Test 12: Enc MixColumns - byte3 input nonzero [REQ_ENC_MIXCOLUMNS]
        mix_in = 32'hA5000000;
        check_enc(mix_in, "byte3_input_nonzero");
        $display("PASS: enc byte3_input_nonzero");
        
        // Test 13: Enc MixColumns - all bytes distinct [REQ_ENC_MIXCOLUMNS]
        mix_in = 32'h0F1E2D3C;
        check_enc(mix_in, "all_bytes_distinct");
        $display("PASS: enc all_bytes_distinct");
        
        // Test 14: Dec y0 y1 - y0 input nonzero [REQ_DEC_Y0_Y1]
        mix_in = 32'h00000100;
        check_dec(mix_in, "y0_input_nonzero");
        $display("PASS: dec y0_input_nonzero");
        
        // Test 15: Dec y0 y1 - y1 input nonzero [REQ_DEC_Y0_Y1]
        mix_in = 32'h00010000;
        check_dec(mix_in, "y1_input_nonzero");
        $display("PASS: dec y1_input_nonzero");
        
        // Test 16: Dec y0 y1 - both inputs nonzero [REQ_DEC_Y0_Y1]
        mix_in = 32'h00010100;
        check_dec(mix_in, "both_inputs_nonzero");
        $display("PASS: dec both_inputs_nonzero");
        
        // Test 17: Dec y2 - y0 y1 distinct [REQ_DEC_Y2]
        mix_in = 32'h00010200;
        check_dec(mix_in, "y0_y1_distinct");
        $display("PASS: dec y0_y1_distinct");
        
        // Test 18: Dec y2 - y0 y1 same [REQ_DEC_Y2]
        mix_in = 32'h00000000;
        check_dec(mix_in, "y0_y1_same");
        $display("PASS: dec y0_y1_same");
        
        // Test 19: Dec MixColumns - dec input nonzero [REQ_DEC_MIXCOLUMNS]
        mix_in = 32'h000000A5;
        check_dec(mix_in, "dec_input_nonzero");
        $display("PASS: dec_input_nonzero");
        
        // Test 20: Dec MixColumns - dec all bytes distinct [REQ_DEC_MIXCOLUMNS]
        mix_in = 32'h0F1E2D3C;
        check_dec(mix_in, "dec_all_bytes_distinct");
        $display("PASS: dec_all_bytes_distinct");
        
        // Test 21: Dec MixColumns - dec y0 y1 distinct [REQ_DEC_MIXCOLUMNS]
        mix_in = 32'h01020304;
        check_dec(mix_in, "dec_y0_y1_distinct");
        $display("PASS: dec_y0_y1_distinct");
        
        // Test 22: Dec MixColumns - dec zero input [REQ_DEC_MIXCOLUMNS]
        mix_in = 32'h00000000;
        check_dec(mix_in, "dec_zero_input");
        $display("PASS: dec_zero_input");
        
        // Additional edge cases
        // Test all FF
        mix_in = 32'hFFFFFFFF;
        check_both(mix_in, "all_FF");
        $display("PASS: all_FF");
        
        // Test alternating pattern
        mix_in = 32'hAA55AA55;
        check_both(mix_in, "alternating");
        $display("PASS: alternating");
        
        // Test random patterns
        mix_in = 32'h12345678;
        check_both(mix_in, "random1");
        $display("PASS: random1");
        
        mix_in = 32'h9ABCDEF0;
        check_both(mix_in, "random2");
        $display("PASS: random2");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
