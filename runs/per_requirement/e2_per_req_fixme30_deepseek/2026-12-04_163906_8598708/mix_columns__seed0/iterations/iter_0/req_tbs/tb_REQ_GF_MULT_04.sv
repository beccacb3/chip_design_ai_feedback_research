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
    logic [7:0] test_byte;
    logic [7:0] expected_mult4;
    logic [7:0] actual_mult4;
    logic [7:0] y0, y1, y2;
    logic [7:0] col0, col1, col2, col3;
    logic [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
    logic [7:0] expected_enc0, expected_enc1, expected_enc2, expected_enc3;
    logic [7:0] expected_dec0, expected_dec1, expected_dec2, expected_dec3;
    
    // Function to compute AES multiplication by 4 (reference model)
    function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] a);
        logic [7:0] temp;
        logic [7:0] result;
        begin
            // Left shift by 2
            temp = a << 2;
            // Conditional XORs based on bits 6 and 7
            if (a[7]) temp = temp ^ 8'h1b;
            if (a[6]) temp = temp ^ 8'h36;
            result = temp;
            return result;
        end
    endfunction
    
    // Function to compute AES multiplication by 2 (reference model)
    function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = (a << 1);
            if (a[7]) result = result ^ 8'h1b;
            return result;
        end
    endfunction
    
    // Task to check a single test case
    task automatic check_mult4_case(input logic [7:0] input_byte, input string scenario);
        logic [7:0] expected;
        logic [7:0] actual;
        begin
            // Set up test input
            mix_in = {input_byte, 8'h00, 8'h00, 8'h00};
            #1;
            
            // Extract col[0] from mix_in
            col0 = mix_in[7:0];
            
            // Compute expected using reference function
            expected = aes_mult_04_ref(input_byte);
            
            // Extract actual from DUT outputs
            // For encryption: mix_out_enc[7:0] = col0*2 ^ col1*2 ^ col2 ^ col3
            // For decryption: mix_out_dec[7:0] = col0*4 ^ col1*2 ^ col2*2 ^ col3*2
            // Since col1=col2=col3=0, we can extract the multiplication results
            // mix_out_enc[7:0] = col0*2 (since col1=col2=col3=0)
            // mix_out_dec[7:0] = col0*4 (since col1=col2=col3=0)
            
            // For decryption output, we can extract the *4 result
            actual = mix_out_dec[7:0];
            
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: Expected 0x%02h, got 0x%02h for input 0x%02h", 
                       scenario, expected, actual, input_byte);
            end
            
            // Also verify encryption output for completeness
            expected = aes_mult_02_ref(input_byte);
            actual = mix_out_enc[7:0];
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s (enc check): Expected 0x%02h, got 0x%02h for input 0x%02h", 
                       scenario, expected, actual, input_byte);
            end
        end
    endtask
    
    // Task to verify full column transformation
    task automatic check_full_column(input logic [31:0] input_col, input string scenario);
        logic [7:0] a0, a1, a2, a3;
        logic [7:0] e0, e1, e2, e3;
        logic [7:0] d0, d1, d2, d3;
        logic [7:0] t0, t1, t2, t3;
        logic [7:0] y0_ref, y1_ref, y2_ref;
        begin
            // Extract input bytes
            a0 = input_col[7:0];
            a1 = input_col[15:8];
            a2 = input_col[23:16];
            a3 = input_col[31:24];
            
            // Compute expected encryption output
            e0 = aes_mult_02_ref(a0) ^ aes_mult_02_ref(a1) ^ a2 ^ a3;
            e1 = a0 ^ aes_mult_02_ref(a1) ^ aes_mult_02_ref(a2) ^ a3;
            e2 = a0 ^ a1 ^ aes_mult_02_ref(a2) ^ aes_mult_02_ref(a3);
            e3 = aes_mult_02_ref(a0) ^ a1 ^ a2 ^ aes_mult_02_ref(a3);
            
            // Compute expected decryption output
            t0 = aes_mult_04_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_02_ref(a2) ^ aes_mult_02_ref(a3);
            t1 = aes_mult_02_ref(a0) ^ aes_mult_04_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_02_ref(a3);
            t2 = aes_mult_02_ref(a0) ^ aes_mult_02_ref(a1) ^ aes_mult_04_ref(a2) ^ aes_mult_04_ref(a3);
            t3 = aes_mult_04_ref(a0) ^ aes_mult_02_ref(a1) ^ aes_mult_02_ref(a2) ^ aes_mult_04_ref(a3);
            
            // Apply input
            mix_in = input_col;
            #1;
            
            // Check encryption output
            if (mix_out_enc[7:0] !== e0 || mix_out_enc[15:8] !== e1 || 
                mix_out_enc[23:16] !== e2 || mix_out_enc[31:24] !== e3) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: Encryption mismatch. Expected 0x%08h, got 0x%08h", 
                       scenario, {e3, e2, e1, e0}, mix_out_enc);
            end
            
            // Check decryption output
            if (mix_out_dec[7:0] !== t0 || mix_out_dec[15:8] !== t1 || 
                mix_out_dec[23:16] !== t2 || mix_out_dec[31:24] !== t3) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: Decryption mismatch. Expected 0x%08h, got 0x%08h", 
                       scenario, {t3, t2, t1, t0}, mix_out_dec);
            end
        end
    endtask
    
    initial begin
        // Test scenario y0_upper_bits_00: bits 7:6 = 00
        check_mult4_case(8'h00, "y0_upper_bits_00");
        check_mult4_case(8'h10, "y0_upper_bits_00");
        check_mult4_case(8'h20, "y0_upper_bits_00");
        check_mult4_case(8'h30, "y0_upper_bits_00");
        
        // Test scenario y0_upper_bits_01: bits 7:6 = 01
        check_mult4_case(8'h40, "y0_upper_bits_01");
        check_mult4_case(8'h50, "y0_upper_bits_01");
        check_mult4_case(8'h60, "y0_upper_bits_01");
        check_mult4_case(8'h70, "y0_upper_bits_01");
        
        // Test scenario y0_upper_bits_10: bits 7:6 = 10
        check_mult4_case(8'h80, "y0_upper_bits_10");
        check_mult4_case(8'h90, "y0_upper_bits_10");
        check_mult4_case(8'hA0, "y0_upper_bits_10");
        check_mult4_case(8'hB0, "y0_upper_bits_10");
        
        // Test scenario y0_upper_bits_11: bits 7:6 = 11
        check_mult4_case(8'hC0, "y0_upper_bits_11");
        check_mult4_case(8'hD0, "y0_upper_bits_11");
        check_mult4_case(8'hE0, "y0_upper_bits_11");
        check_mult4_case(8'hF0, "y0_upper_bits_11");
        
        // Test scenario y1_upper_bits_00: bits 7:6 = 00
        check_mult4_case(8'h01, "y1_upper_bits_00");
        check_mult4_case(8'h11, "y1_upper_bits_00");
        check_mult4_case(8'h21, "y1_upper_bits_00");
        check_mult4_case(8'h31, "y1_upper_bits_00");
        
        // Test scenario y1_upper_bits_01: bits 7:6 = 01
        check_mult4_case(8'h41, "y1_upper_bits_01");
        check_mult4_case(8'h51, "y1_upper_bits_01");
        check_mult4_case(8'h61, "y1_upper_bits_01");
        check_mult4_case(8'h71, "y1_upper_bits_01");
        
        // Test scenario y1_upper_bits_10: bits 7:6 = 10
        check_mult4_case(8'h81, "y1_upper_bits_10");
        check_mult4_case(8'h91, "y1_upper_bits_10");
        check_mult4_case(8'hA1, "y1_upper_bits_10");
        check_mult4_case(8'hB1, "y1_upper_bits_10");
        
        // Test scenario y1_upper_bits_11: bits 7:6 = 11
        check_mult4_case(8'hC1, "y1_upper_bits_11");
        check_mult4_case(8'hD1, "y1_upper_bits_11");
        check_mult4_case(8'hE1, "y1_upper_bits_11");
        check_mult4_case(8'hF1, "y1_upper_bits_11");
        
        // Additional edge cases
        check_mult4_case(8'hFF, "all_ones");
        check_mult4_case(8'h7F, "max_positive");
        check_mult4_case(8'h80, "min_negative");
        
        // Full column tests to verify integration
        check_full_column(32'h00000000, "zero_column");
        check_full_column(32'hFFFFFFFF, "all_ones_column");
        check_full_column(32'h12345678, "random_column_1");
        check_full_column(32'h87654321, "random_column_2");
        check_full_column(32'hA5A5A5A5, "pattern_column");
        check_full_column(32'h5A5A5A5A, "inverse_pattern_column");
        
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
