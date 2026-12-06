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
    
    // Helper function to compute AES multiplication by 2 in GF(2^8)
    function [7:0] aes_mult_02;
        input [7:0] byte_in;
        logic [7:0] result;
        begin
            result = byte_in << 1;
            if (byte_in[7]) begin
                result = result ^ 8'h1B;
            end
            aes_mult_02 = result;
        end
    endfunction
    
    // Helper function to compute AES multiplication by 3 in GF(2^8)
    function [7:0] aes_mult_03;
        input [7:0] byte_in;
        logic [7:0] mult2_result;
        begin
            mult2_result = aes_mult_02(byte_in);
            aes_mult_03 = mult2_result ^ byte_in;
        end
    endfunction
    
    // Helper function to compute AES multiplication by 4 in GF(2^8)
    function [7:0] aes_mult_04;
        input [7:0] byte_in;
        logic [7:0] mult2_result;
        begin
            mult2_result = aes_mult_02(byte_in);
            aes_mult_04 = aes_mult_02(mult2_result);
        end
    endfunction
    
    // Helper function to compute AES multiplication by 9 in GF(2^8)
    function [7:0] aes_mult_09;
        input [7:0] byte_in;
        logic [7:0] mult4_result;
        begin
            mult4_result = aes_mult_04(byte_in);
            aes_mult_09 = mult4_result ^ byte_in;
        end
    endfunction
    
    // Helper function to compute AES multiplication by 11 in GF(2^8)
    function [7:0] aes_mult_11;
        input [7:0] byte_in;
        logic [7:0] mult8_result;
        logic [7:0] mult2_result;
        logic [7:0] mult4_result;
        begin
            mult2_result = aes_mult_02(byte_in);
            mult4_result = aes_mult_04(byte_in);
            mult8_result = aes_mult_02(mult4_result);
            aes_mult_11 = mult8_result ^ mult2_result ^ byte_in;
        end
    endfunction
    
    // Helper function to compute AES multiplication by 13 in GF(2^8)
    function [7:0] aes_mult_13;
        input [7:0] byte_in;
        logic [7:0] mult8_result;
        logic [7:0] mult4_result;
        logic [7:0] mult2_result;
        begin
            mult2_result = aes_mult_02(byte_in);
            mult4_result = aes_mult_04(byte_in);
            mult8_result = aes_mult_02(mult4_result);
            aes_mult_13 = mult8_result ^ mult4_result ^ byte_in;
        end
    endfunction
    
    // Helper function to compute AES multiplication by 14 in GF(2^8)
    function [7:0] aes_mult_14;
        input [7:0] byte_in;
        logic [7:0] mult8_result;
        logic [7:0] mult4_result;
        logic [7:0] mult2_result;
        begin
            mult2_result = aes_mult_02(byte_in);
            mult4_result = aes_mult_04(byte_in);
            mult8_result = aes_mult_02(mult4_result);
            aes_mult_14 = mult8_result ^ mult4_result ^ mult2_result;
        end
    endfunction
    
    // Helper function to compute expected MixColumns encryption output
    function [31:0] compute_expected_enc;
        input [31:0] input_val;
        logic [7:0] b0, b1, b2, b3;
        logic [7:0] r0, r1, r2, r3;
        logic [7:0] mult2_0, mult2_1, mult2_2, mult2_3;
        logic [7:0] mult3_0, mult3_1, mult3_2, mult3_3;
        
        begin
            // Extract bytes (col[0] is LSB, col[3] is MSB)
            b0 = input_val[7:0];
            b1 = input_val[15:8];
            b2 = input_val[23:16];
            b3 = input_val[31:24];
            
            // Compute multiplications
            mult2_0 = aes_mult_02(b0);
            mult2_1 = aes_mult_02(b1);
            mult2_2 = aes_mult_02(b2);
            mult2_3 = aes_mult_02(b3);
            
            mult3_0 = aes_mult_03(b0);
            mult3_1 = aes_mult_03(b1);
            mult3_2 = aes_mult_03(b2);
            mult3_3 = aes_mult_03(b3);
            
            // MixColumns encryption formula (AES standard)
            r0 = mult2_0 ^ mult3_1 ^ b2 ^ b3;
            r1 = b0 ^ mult2_1 ^ mult3_2 ^ b3;
            r2 = b0 ^ b1 ^ mult2_2 ^ mult3_3;
            r3 = mult3_0 ^ b1 ^ b2 ^ mult2_3;
            
            compute_expected_enc = {r3, r2, r1, r0};
        end
    endfunction
    
    // Helper function to compute expected inverse MixColumns decryption output
    function [31:0] compute_expected_dec;
        input [31:0] input_val;
        logic [7:0] b0, b1, b2, b3;
        logic [7:0] r0, r1, r2, r3;
        logic [7:0] mult9_0, mult9_1, mult9_2, mult9_3;
        logic [7:0] mult11_0, mult11_1, mult11_2, mult11_3;
        logic [7:0] mult13_0, mult13_1, mult13_2, mult13_3;
        logic [7:0] mult14_0, mult14_1, mult14_2, mult14_3;
        
        begin
            // Extract bytes (col[0] is LSB, col[3] is MSB)
            b0 = input_val[7:0];
            b1 = input_val[15:8];
            b2 = input_val[23:16];
            b3 = input_val[31:24];
            
            // Compute multiplications
            mult9_0 = aes_mult_09(b0);
            mult9_1 = aes_mult_09(b1);
            mult9_2 = aes_mult_09(b2);
            mult9_3 = aes_mult_09(b3);
            
            mult11_0 = aes_mult_11(b0);
            mult11_1 = aes_mult_11(b1);
            mult11_2 = aes_mult_11(b2);
            mult11_3 = aes_mult_11(b3);
            
            mult13_0 = aes_mult_13(b0);
            mult13_1 = aes_mult_13(b1);
            mult13_2 = aes_mult_13(b2);
            mult13_3 = aes_mult_13(b3);
            
            mult14_0 = aes_mult_14(b0);
            mult14_1 = aes_mult_14(b1);
            mult14_2 = aes_mult_14(b2);
            mult14_3 = aes_mult_14(b3);
            
            // Inverse MixColumns decryption formula (AES standard)
            r0 = mult14_0 ^ mult11_1 ^ mult13_2 ^ mult9_3;
            r1 = mult9_0 ^ mult14_1 ^ mult11_2 ^ mult13_3;
            r2 = mult13_0 ^ mult9_1 ^ mult14_2 ^ mult11_3;
            r3 = mult11_0 ^ mult13_1 ^ mult9_2 ^ mult14_3;
            
            compute_expected_dec = {r3, r2, r1, r0};
        end
    endfunction
    
    // Test task to verify MixColumns transformation
    task check_mix_columns;
        input [31:0] test_input;
        input string scenario_name;
        
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        
        begin
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Compute expected values
            expected_enc = compute_expected_enc(test_input);
            expected_dec = compute_expected_dec(test_input);
            
            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: mix_out_enc mismatch. Expected %08h, got %08h", 
                       scenario_name, expected_enc, mix_out_enc);
            end
            
            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: mix_out_dec mismatch. Expected %08h, got %08h", 
                       scenario_name, expected_dec, mix_out_dec);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Scenario 1: byte0_distinct - Only byte0 is non-zero
        check_mix_columns(32'h000000AB, "byte0_distinct");
        
        // Scenario 2: byte3_distinct - Only byte3 is non-zero
        check_mix_columns(32'hCD000000, "byte3_distinct");
        
        // Scenario 3: all_bytes_distinct - All bytes have different values
        check_mix_columns(32'hA1B2C3D4, "all_bytes_distinct");
        
        // Additional edge case: all bytes zero
        check_mix_columns(32'h00000000, "all_zero");
        
        // Additional edge case: all bytes 0xFF
        check_mix_columns(32'hFFFFFFFF, "all_FF");
        
        // Additional edge case: alternating patterns
        check_mix_columns(32'h0F0F0F0F, "alternating_0F");
        check_mix_columns(32'hF0F0F0F0, "alternating_F0");
        
        // Display success message
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
