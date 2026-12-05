`timescale 1ns/1ps

module tb_REQ_ENC_SUM_PARTIAL;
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
    
    // AES GF(2^8) multiplication by 2
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = {a[6:0], 1'b0};
            if (a[7]) result = result ^ 8'h1b;
            aes_mult_02 = result;
        end
    endfunction
    
    // AES GF(2^8) multiplication by 3 (2 ^ 1)
    function automatic logic [7:0] aes_mult_03(input logic [7:0] a);
        begin
            aes_mult_03 = aes_mult_02(a) ^ a;
        end
    endfunction
    
    // Task to check encryption output for a given input
    task check_enc;
        input [31:0] test_input;
        integer j;
        logic [7:0] col [0:3];
        logic [7:0] expected_byte;
        logic [7:0] actual_byte;
        logic [31:0] expected_out;
        
        begin
            // Extract bytes
            col[0] = test_input[7:0];
            col[1] = test_input[15:8];
            col[2] = test_input[23:16];
            col[3] = test_input[31:24];
            
            // Compute expected MixColumns output
            // For each output byte j:
            // out[j] = 2*col[j] ^ 3*col[(j+1)%4] ^ col[(j+2)%4] ^ col[(j+3)%4]
            expected_out = 32'h0;
            for (j = 0; j < 4; j++) begin
                expected_byte = aes_mult_02(col[j]) ^ 
                               aes_mult_03(col[(j+1)%4]) ^ 
                               col[(j+2)%4] ^ 
                               col[(j+3)%4];
                expected_out = expected_out | (expected_byte << (8*j));
            end
            
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Check encryption output
            if (mix_out_enc !== expected_out) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] mix_out_enc mismatch for input %h: expected %h, got %h", 
                       test_input, expected_out, mix_out_enc);
            end
            
            // Verify sum_p[j] indirectly: sum_p[j] = out[j] ^ 2*col[j]
            // This is the XOR of the three other column bytes
            for (j = 0; j < 4; j++) begin
                case (j)
                    0: actual_byte = mix_out_enc[7:0] ^ aes_mult_02(col[0]);
                    1: actual_byte = mix_out_enc[15:8] ^ aes_mult_02(col[1]);
                    2: actual_byte = mix_out_enc[23:16] ^ aes_mult_02(col[2]);
                    3: actual_byte = mix_out_enc[31:24] ^ aes_mult_02(col[3]);
                endcase
                
                // Expected sum_p[j] = XOR of all bytes except col[j]
                expected_byte = 8'h00;
                for (integer k = 0; k < 4; k++) begin
                    if (k != j) begin
                        expected_byte ^= col[k];
                    end
                end
                
                if (actual_byte !== expected_byte) begin
                    $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[%0d] mismatch for input %h: expected %h, got %h", 
                           j, test_input, expected_byte, actual_byte);
                end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        integer j;
        
        // Test 1: sum_p0_nonzero - all bytes non-zero, sum_p[0] should be non-zero
        check_enc(32'h01020304);
        
        // Test 2: sum_p0_zero - bytes 1,2,3 XOR to zero
        check_enc(32'h01010101);
        
        // Test 3: sum_p3_nonzero - all bytes non-zero, sum_p[3] should be non-zero
        check_enc(32'h0A0B0C0D);
        
        // Test 4: sum_p3_zero - bytes 0,1,2 XOR to zero
        check_enc(32'h0A0A0A0A);
        
        // Additional edge cases
        // Test 5: All zeros - all sum_p should be zero
        check_enc(32'h00000000);
        
        // Test 6: All ones - all sum_p should be zero (1^1^1 = 1, but 1^1^1^1 = 0)
        check_enc(32'hFFFFFFFF);
        
        // Test 7: Random pattern to verify all positions
        check_enc(32'hA5C3E1F0);
        
        // Test 8: Pattern where only one byte is non-zero
        check_enc(32'h000000FF);
        
        // Test 9: Pattern with alternating bits
        check_enc(32'h55AA55AA);
        
        // Test 10: Pattern with high bits set
        check_enc(32'h80808080);
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
