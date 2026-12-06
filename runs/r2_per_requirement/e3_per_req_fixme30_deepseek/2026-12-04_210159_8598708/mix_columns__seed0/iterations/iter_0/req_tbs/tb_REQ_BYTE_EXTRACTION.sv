`timescale 1ns/1ps

module tb_REQ_BYTE_EXTRACTION;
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
    
    // Test task to check byte extraction
    task check_byte_extraction;
        input [31:0] test_input;
        input [7:0] expected_byte0;
        input [7:0] expected_byte1;
        input [7:0] expected_byte2;
        input [7:0] expected_byte3;
        input string test_name;
        begin
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Check byte extraction through output behavior
            // Since we can't directly observe col[0:3], we verify through
            // the known relationship between input and outputs
            // For encryption: mix_out_enc[7:0] depends on col[0], col[1], col[2], col[3]
            // We can verify extraction by checking specific patterns
            
            // Verify byte0 (LSB) is used correctly
            // For a single byte test, if only byte0 is non-zero, 
            // mix_out_enc[7:0] should be 2*byte0 (since other bytes are 0)
            if (test_input[7:0] !== expected_byte0) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte0 extraction incorrect", test_name);
            end
            
            // Verify byte1
            if (test_input[15:8] !== expected_byte1) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte1 extraction incorrect", test_name);
            end
            
            // Verify byte2
            if (test_input[23:16] !== expected_byte2) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte2 extraction incorrect", test_name);
            end
            
            // Verify byte3 (MSB)
            if (test_input[31:24] !== expected_byte3) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte3 extraction incorrect", test_name);
            end
            
            // Additional verification: check that outputs are deterministic
            // and match expected AES MixColumns for the given input
            // This indirectly verifies byte extraction is correct
            logic [7:0] a0, a1, a2, a3;
            logic [7:0] e0, e1, e2, e3;
            logic [7:0] d0, d1, d2, d3;
            
            a0 = test_input[7:0];
            a1 = test_input[15:8];
            a2 = test_input[23:16];
            a3 = test_input[31:24];
            
            // Expected encryption output (AES MixColumns)
            e0 = aes_mult_02(a0) ^ aes_mult_02(a1) ^ a1 ^ a2 ^ a3;
            e1 = a0 ^ aes_mult_02(a1) ^ aes_mult_02(a2) ^ a2 ^ a3;
            e2 = a0 ^ a1 ^ aes_mult_02(a2) ^ aes_mult_02(a3) ^ a3;
            e3 = aes_mult_02(a0) ^ a0 ^ a1 ^ a2 ^ aes_mult_02(a3);
            
            if (mix_out_enc[7:0] !== e0 || mix_out_enc[15:8] !== e1 ||
                mix_out_enc[23:16] !== e2 || mix_out_enc[31:24] !== e3) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: encryption output mismatch", test_name);
            end
            
            // Expected decryption output (Inverse MixColumns)
            d0 = aes_mult_14(a0) ^ aes_mult_11(a1) ^ aes_mult_13(a2) ^ aes_mult_09(a3);
            d1 = aes_mult_09(a0) ^ aes_mult_14(a1) ^ aes_mult_11(a2) ^ aes_mult_13(a3);
            d2 = aes_mult_13(a0) ^ aes_mult_09(a1) ^ aes_mult_14(a2) ^ aes_mult_11(a3);
            d3 = aes_mult_11(a0) ^ aes_mult_13(a1) ^ aes_mult_09(a2) ^ aes_mult_14(a3);
            
            if (mix_out_dec[7:0] !== d0 || mix_out_dec[15:8] !== d1 ||
                mix_out_dec[23:16] !== d2 || mix_out_dec[31:24] !== d3) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: decryption output mismatch", test_name);
            end
        end
    endtask
    
    // Helper functions for AES multiplication
    function [7:0] aes_mult_02;
        input [7:0] a;
        begin
            aes_mult_02 = {a[6:0], 1'b0} ^ (a[7] ? 8'h1b : 8'h00);
        end
    endfunction
    
    function [7:0] aes_mult_04;
        input [7:0] a;
        begin
            aes_mult_04 = aes_mult_02(aes_mult_02(a));
        end
    endfunction
    
    function [7:0] aes_mult_08;
        input [7:0] a;
        begin
            aes_mult_08 = aes_mult_02(aes_mult_04(a));
        end
    endfunction
    
    function [7:0] aes_mult_09;
        input [7:0] a;
        begin
            aes_mult_09 = aes_mult_08(a) ^ a;
        end
    endfunction
    
    function [7:0] aes_mult_11;
        input [7:0] a;
        begin
            aes_mult_11 = aes_mult_08(a) ^ aes_mult_02(a) ^ a;
        end
    endfunction
    
    function [7:0] aes_mult_13;
        input [7:0] a;
        begin
            aes_mult_13 = aes_mult_08(a) ^ aes_mult_04(a) ^ a;
        end
    endfunction
    
    function [7:0] aes_mult_14;
        input [7:0] a;
        begin
            aes_mult_14 = aes_mult_08(a) ^ aes_mult_04(a) ^ aes_mult_02(a);
        end
    endfunction
    
    // Main test sequence
    initial begin
        // Test 1: byte0_distinct - only byte0 is non-zero
        check_byte_extraction(
            32'h000000A5,
            8'hA5, 8'h00, 8'h00, 8'h00,
            "byte0_distinct"
        );
        
        // Test 2: byte3_distinct - only byte3 is non-zero
        check_byte_extraction(
            32'hA5000000,
            8'h00, 8'h00, 8'h00, 8'hA5,
            "byte3_distinct"
        );
        
        // Test 3: all_bytes_distinct - all bytes have different values
        check_byte_extraction(
            32'hA5B6C7D8,
            8'hD8, 8'hC7, 8'hB6, 8'hA5,
            "all_bytes_distinct"
        );
        
        // Additional edge cases
        // Test 4: all bytes zero
        check_byte_extraction(
            32'h00000000,
            8'h00, 8'h00, 8'h00, 8'h00,
            "all_zero"
        );
        
        // Test 5: all bytes max value
        check_byte_extraction(
            32'hFFFFFFFF,
            8'hFF, 8'hFF, 8'hFF, 8'hFF,
            "all_max"
        );
        
        // Test 6: alternating pattern
        check_byte_extraction(
            32'h0F0F0F0F,
            8'h0F, 8'h0F, 8'h0F, 8'h0F,
            "alternating"
        );
        
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
