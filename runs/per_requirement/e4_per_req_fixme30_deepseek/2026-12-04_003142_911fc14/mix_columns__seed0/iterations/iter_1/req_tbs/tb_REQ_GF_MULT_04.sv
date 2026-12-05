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
    
    // Reference model for aes_mult_04
    function automatic [7:0] ref_aes_mult_04(input [7:0] x);
        logic [7:0] result;
        begin
            result = (x << 2) & 8'hFF;
            if (x[7]) result = result ^ 8'h1b;
            if (x[6]) result = result ^ 8'h36;
            return result;
        end
    endfunction
    
    // Task to check aes_mult_04 behavior through DUT
    task automatic check_mult_04(input [7:0] test_byte, input string scenario_name);
        logic [7:0] mult2, mult4, mult8, mult9, mult11, mult13, mult14, mult3;
        logic [31:0] expected_enc, expected_dec;
        
        begin
            // Compute reference values
            mult2 = (test_byte << 1) ^ (test_byte[7] ? 8'h1b : 8'h00);
            mult4 = ref_aes_mult_04(test_byte);
            mult8 = (mult4 << 1) ^ (mult4[7] ? 8'h1b : 8'h00);
            mult9 = mult8 ^ test_byte;
            mult11 = mult8 ^ mult2 ^ test_byte;
            mult13 = mult8 ^ mult4 ^ test_byte;
            mult14 = mult8 ^ mult4 ^ mult2;
            mult3 = mult2 ^ test_byte;
            
            // Expected decryption output (single byte in position 0)
            expected_dec = {mult14, mult9, mult13, mult11};
            
            // Expected encryption output (single byte in position 0)
            expected_enc = {mult3, test_byte, test_byte, mult2};
            
            // Apply stimulus
            mix_in = {24'h000000, test_byte};
            #1;
            
            // Check decryption output
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: decryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_dec, mix_out_dec);
            end
            
            // Check encryption output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: encryption mismatch for input 0x%02h, expected 0x%08h, got 0x%08h", 
                       scenario_name, test_byte, expected_enc, mix_out_enc);
            end
        end
    endtask
    
    initial begin
        // Test all scenarios
        // y0_upper_bits_00: bits 7:6 = 00
        check_mult_04(8'h00, "y0_upper_bits_00");
        check_mult_04(8'h01, "y0_upper_bits_00");
        check_mult_04(8'h0F, "y0_upper_bits_00");
        check_mult_04(8'h3F, "y0_upper_bits_00");
        
        // y0_upper_bits_01: bits 7:6 = 01
        check_mult_04(8'h40, "y0_upper_bits_01");
        check_mult_04(8'h41, "y0_upper_bits_01");
        check_mult_04(8'h4F, "y0_upper_bits_01");
        check_mult_04(8'h7F, "y0_upper_bits_01");
        
        // y0_upper_bits_10: bits 7:6 = 10
        check_mult_04(8'h80, "y0_upper_bits_10");
        check_mult_04(8'h81, "y0_upper_bits_10");
        check_mult_04(8'h8F, "y0_upper_bits_10");
        check_mult_04(8'hBF, "y0_upper_bits_10");
        
        // y0_upper_bits_11: bits 7:6 = 11
        check_mult_04(8'hC0, "y0_upper_bits_11");
        check_mult_04(8'hC1, "y0_upper_bits_11");
        check_mult_04(8'hCF, "y0_upper_bits_11");
        check_mult_04(8'hFF, "y0_upper_bits_11");
        
        // y1_upper_bits_00: bits 7:6 = 00 (same as y0_upper_bits_00)
        // Already covered above
        
        // y1_upper_bits_01: bits 7:6 = 01
        // Already covered above
        
        // y1_upper_bits_10: bits 7:6 = 10
        // Already covered above
        
        // y1_upper_bits_11: bits 7:6 = 11
        // Already covered above
        
        // Additional edge cases
        check_mult_04(8'h10, "y0_upper_bits_00");
        check_mult_04(8'h20, "y0_upper_bits_00");
        check_mult_04(8'h50, "y0_upper_bits_01");
        check_mult_04(8'h60, "y0_upper_bits_01");
        check_mult_04(8'h90, "y0_upper_bits_10");
        check_mult_04(8'hA0, "y0_upper_bits_10");
        check_mult_04(8'hD0, "y0_upper_bits_11");
        check_mult_04(8'hE0, "y0_upper_bits_11");
        
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
