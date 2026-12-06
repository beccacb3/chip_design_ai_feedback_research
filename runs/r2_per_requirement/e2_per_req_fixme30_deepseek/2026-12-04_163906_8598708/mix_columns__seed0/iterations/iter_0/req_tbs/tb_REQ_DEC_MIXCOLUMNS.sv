`timescale 1ns/1ps

module tb_REQ_DEC_MIXCOLUMNS;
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
    
    // Testbench local functions for AES GF(2^8) multiplication
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        return aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Reference model for inverse MixColumns
    function automatic logic [31:0] ref_mix_out_dec(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] enc [0:3];
        logic [7:0] y0, y1, y2;
        logic [7:0] dec [0:3];
        
        // Extract bytes
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Compute encryption output first (as per spec)
        enc[0] = aes_mult_02(col[0]) ^ aes_mult_02(col[1]) ^ col[1] ^ col[2] ^ col[3];
        enc[1] = col[0] ^ aes_mult_02(col[1]) ^ aes_mult_02(col[2]) ^ col[2] ^ col[3];
        enc[2] = col[0] ^ col[1] ^ aes_mult_02(col[2]) ^ aes_mult_02(col[3]) ^ col[3];
        enc[3] = aes_mult_02(col[0]) ^ col[0] ^ col[1] ^ col[2] ^ aes_mult_02(col[3]);
        
        // Compute decryption correction values
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2 = aes_mult_02(y0 ^ y1);
        
        // Compute decryption output
        dec[0] = enc[0] ^ y0 ^ y2;
        dec[1] = enc[1] ^ y1 ^ y2;
        dec[2] = enc[2] ^ y0 ^ y2;
        dec[3] = enc[3] ^ y1 ^ y2;
        
        return {dec[3], dec[2], dec[1], dec[0]};
    endfunction
    
    // Task to check decryption output
    task check_dec(input logic [31:0] test_in, input string scenario);
        logic [31:0] expected;
        expected = ref_mix_out_dec(test_in);
        mix_in = test_in;
        #1; // Allow combinational logic to settle
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_dec mismatch. Input=%h Expected=%h Got=%h", 
                   scenario, test_in, expected, mix_out_dec);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: dec_zero_input
        check_dec(32'h00000000, "dec_zero_input");
        
        // Test 2: dec_input_nonzero - simple nonzero values
        check_dec(32'h01020304, "dec_input_nonzero");
        check_dec(32'h0A0B0C0D, "dec_input_nonzero");
        check_dec(32'hFF0000FF, "dec_input_nonzero");
        
        // Test 3: dec_all_bytes_distinct - all bytes different
        check_dec(32'h01020304, "dec_all_bytes_distinct");
        check_dec(32'h10203040, "dec_all_bytes_distinct");
        check_dec(32'hA1B2C3D4, "dec_all_bytes_distinct");
        
        // Test 4: dec_y0_y1_distinct - ensure y0 and y1 are distinct
        // This requires specific input patterns
        // Test with values that produce distinct y0 and y1
        check_dec(32'h12345678, "dec_y0_y1_distinct");
        check_dec(32'hABCDEF01, "dec_y0_y1_distinct");
        check_dec(32'h0F1E2D3C, "dec_y0_y1_distinct");
        
        // Additional edge cases
        check_dec(32'hFFFFFFFF, "dec_input_nonzero");
        check_dec(32'h80000000, "dec_input_nonzero");
        check_dec(32'h00000001, "dec_input_nonzero");
        
        // Verify that mix_out_enc is also correct for these inputs
        // (implicitly checked through dec computation, but verify explicitly)
        for (int i = 0; i < 10; i++) begin
            logic [31:0] test_val;
            logic [31:0] expected_enc;
            logic [7:0] col [0:3];
            
            test_val = $urandom;
            mix_in = test_val;
            #1;
            
            // Compute expected encryption output
            for (int j = 0; j < 4; j++) begin
                col[j] = test_val[j*8 +: 8];
            end
            expected_enc = {
                (aes_mult_02(col[0]) ^ aes_mult_02(col[1]) ^ col[1] ^ col[2] ^ col[3]),
                (col[0] ^ aes_mult_02(col[1]) ^ aes_mult_02(col[2]) ^ col[2] ^ col[3]),
                (col[0] ^ col[1] ^ aes_mult_02(col[2]) ^ aes_mult_02(col[3]) ^ col[3]),
                (aes_mult_02(col[0]) ^ col[0] ^ col[1] ^ col[2] ^ aes_mult_02(col[3]))
            };
            
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] mix_out_enc mismatch. Input=%h Expected=%h Got=%h", 
                       test_val, expected_enc, mix_out_enc);
            end
            
            // Check decryption for random values
            check_dec(test_val, "random");
        end
        
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end

endmodule
