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
    
    // Testbench local variables
    logic [7:0] a0, a1, a2, a3;
    logic [7:0] e0, e1, e2, e3;
    logic [7:0] d0, d1, d2, d3;
    logic [31:0] expected_enc, expected_dec;
    
    // Reference AES multiplication by 2
    function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = (a << 1);
            if (a[7]) result = result ^ 8'h1b;
            return result;
        end
    endfunction
    
    // Reference AES multiplication by 3 (2*x ^ x)
    function automatic logic [7:0] aes_mult_03_ref(input logic [7:0] a);
        begin
            return aes_mult_02_ref(a) ^ a;
        end
    endfunction
    
    // Reference AES multiplication by 4
    function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = a << 2;
            if (a[7]) temp = temp ^ 8'h1b;
            if (a[6]) temp = temp ^ 8'h36;
            return temp;
        end
    endfunction
    
    // Task to check full column transformation
    task automatic check_column(input logic [31:0] input_col, input string scenario);
        begin
            // Extract input bytes
            a0 = input_col[7:0];
            a1 = input_col[15:8];
            a2 = input_col[23:16];
            a3 = input_col[31:24];
            
            // Compute expected encryption output (MixColumns)
            // AES encryption matrix: [2 3 1 1; 1 2 3 1; 1 1 2 3; 3 1 1 2]
            e0 = aes_mult_02_ref(a0) ^ aes_mult_03_ref(a1) ^ a2 ^ a3;
            e1 = a0 ^ aes_mult_02_ref(a1) ^ aes_mult_03_ref(a2) ^ a3;
            e2 = a0 ^ a1 ^ aes_mult_02_ref(a2) ^ aes_mult_03_ref(a3);
            e3 = aes_mult_03_ref(a0) ^ a1 ^ a2 ^ aes_mult_02_ref(a3);
            expected_enc = {e3, e2, e1, e0};
            
            // Compute expected decryption output (Inverse MixColumns)
            // AES inverse matrix: [14 11 13 9; 9 14 11 13; 13 9 14 11; 11 13 9 14]
            // 14 = 4^2^8, 11 = 4^2^1, 13 = 4^8^1, 9 = 8^1
            d0 = aes_mult_04_ref(a0) ^ aes_mult_02_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_02_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_02_ref(a2) ^ aes_mult_04_ref(a3) ^ aes_mult_02_ref(a3);
            d1 = aes_mult_04_ref(a0) ^ aes_mult_02_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_02_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_02_ref(a2) ^ aes_mult_04_ref(a3) ^ aes_mult_02_ref(a3);
            d2 = aes_mult_04_ref(a0) ^ aes_mult_02_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_02_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_02_ref(a2) ^ aes_mult_04_ref(a3) ^ aes_mult_02_ref(a3);
            d3 = aes_mult_04_ref(a0) ^ aes_mult_02_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_02_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_02_ref(a2) ^ aes_mult_04_ref(a3) ^ aes_mult_02_ref(a3);
            expected_dec = {d3, d2, d1, d0};
            
            // Apply input
            mix_in = input_col;
            #1;
            
            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: Encryption mismatch. Expected 0x%08h, got 0x%08h", 
                       scenario, expected_enc, mix_out_enc);
            end
            
            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: Decryption mismatch. Expected 0x%08h, got 0x%08h", 
                       scenario, expected_dec, mix_out_dec);
            end
        end
    endtask
    
    // Task to test specific bit patterns for aes_mult_04
    task automatic check_mult4_pattern(input logic [7:0] byte_val, input string scenario);
        logic [31:0] test_col;
        begin
            // Create test column with byte_val in position 0 and zeros elsewhere
            test_col = {8'h00, 8'h00, 8'h00, byte_val};
            check_column(test_col, scenario);
        end
    endtask
    
    initial begin
        // Test y0_upper_bits_00: bits 7:6 = 00
        check_mult4_pattern(8'h00, "y0_upper_bits_00");
        check_mult4_pattern(8'h10, "y0_upper_bits_00");
        check_mult4_pattern(8'h20, "y0_upper_bits_00");
        check_mult4_pattern(8'h30, "y0_upper_bits_00");
        
        // Test y0_upper_bits_01: bits 7:6 = 01
        check_mult4_pattern(8'h40, "y0_upper_bits_01");
        check_mult4_pattern(8'h50, "y0_upper_bits_01");
        check_mult4_pattern(8'h60, "y0_upper_bits_01");
        check_mult4_pattern(8'h70, "y0_upper_bits_01");
        
        // Test y0_upper_bits_10: bits 7:6 = 10
        check_mult4_pattern(8'h80, "y0_upper_bits_10");
        check_mult4_pattern(8'h90, "y0_upper_bits_10");
        check_mult4_pattern(8'hA0, "y0_upper_bits_10");
        check_mult4_pattern(8'hB0, "y0_upper_bits_10");
        
        // Test y0_upper_bits_11: bits 7:6 = 11
        check_mult4_pattern(8'hC0, "y0_upper_bits_11");
        check_mult4_pattern(8'hD0, "y0_upper_bits_11");
        check_mult4_pattern(8'hE0, "y0_upper_bits_11");
        check_mult4_pattern(8'hF0, "y0_upper_bits_11");
        
        // Test y1_upper_bits_00: bits 7:6 = 00
        check_mult4_pattern(8'h01, "y1_upper_bits_00");
        check_mult4_pattern(8'h11, "y1_upper_bits_00");
        check_mult4_pattern(8'h21, "y1_upper_bits_00");
        check_mult4_pattern(8'h31, "y1_upper_bits_00");
        
        // Test y1_upper_bits_01: bits 7:6 = 01
        check_mult4_pattern(8'h41, "y1_upper_bits_01");
        check_mult4_pattern(8'h51, "y1_upper_bits_01");
        check_mult4_pattern(8'h61, "y1_upper_bits_01");
        check_mult4_pattern(8'h71, "y1_upper_bits_01");
        
        // Test y1_upper_bits_10: bits 7:6 = 10
        check_mult4_pattern(8'h81, "y1_upper_bits_10");
        check_mult4_pattern(8'h91, "y1_upper_bits_10");
        check_mult4_pattern(8'hA1, "y1_upper_bits_10");
        check_mult4_pattern(8'hB1, "y1_upper_bits_10");
        
        // Test y1_upper_bits_11: bits 7:6 = 11
        check_mult4_pattern(8'hC1, "y1_upper_bits_11");
        check_mult4_pattern(8'hD1, "y1_upper_bits_11");
        check_mult4_pattern(8'hE1, "y1_upper_bits_11");
        check_mult4_pattern(8'hF1, "y1_upper_bits_11");
        
        // Additional edge cases
        check_mult4_pattern(8'hFF, "all_ones");
        check_mult4_pattern(8'h7F, "max_positive");
        check_mult4_pattern(8'h80, "min_negative");
        
        // Full column tests to verify integration
        check_column(32'h00000000, "zero_column");
        check_column(32'hFFFFFFFF, "all_ones_column");
        check_column(32'h12345678, "random_column_1");
        check_column(32'h87654321, "random_column_2");
        check_column(32'hA5A5A5A5, "pattern_column");
        check_column(32'h5A5A5A5A, "inverse_pattern_column");
        
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
