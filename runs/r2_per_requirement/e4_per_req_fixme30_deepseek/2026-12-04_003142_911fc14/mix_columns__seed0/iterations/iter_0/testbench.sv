`timescale 1ns/1ps

// ===== Requirement Group: REQ_BYTE_EXTRACTION =====
module tb_REQ_BYTE_EXTRACTION;
    reg __req_done = 1'b0;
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
    
    // Test task to verify byte extraction
    task check_byte_extraction;
        input [31:0] test_input;
        input [7:0] expected_byte0;
        input [7:0] expected_byte1;
        input [7:0] expected_byte2;
        input [7:0] expected_byte3;
        input string scenario_name;
        
        // Local variables for byte extraction
        logic [7:0] actual_byte0, actual_byte1, actual_byte2, actual_byte3;
        
        begin
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Extract bytes from DUT output (indirectly verify through outputs)
            // Since we can't directly access internal signals, we verify through
            // the known relationship between input and outputs for specific patterns
            
            // For byte extraction verification, we use the fact that:
            // - If only byte0 is non-zero, mix_out_enc[7:0] should reflect byte0
            // - If only byte3 is non-zero, mix_out_enc[31:24] should reflect byte3
            // - With all bytes distinct, we can verify each byte position
            
            // Verify byte0 (LSB)
            actual_byte0 = mix_out_enc[7:0];
            if (actual_byte0 !== expected_byte0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte0 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte0, actual_byte0); end
            end
            
            // Verify byte1
            actual_byte1 = mix_out_enc[15:8];
            if (actual_byte1 !== expected_byte1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte1 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte1, actual_byte1); end
            end
            
            // Verify byte2
            actual_byte2 = mix_out_enc[23:16];
            if (actual_byte2 !== expected_byte2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte2 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte2, actual_byte2); end
            end
            
            // Verify byte3 (MSB)
            actual_byte3 = mix_out_enc[31:24];
            if (actual_byte3 !== expected_byte3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte3 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte3, actual_byte3); end
            end
        end
    endtask
    
    // Helper function to compute expected MixColumns encryption output
    function [31:0] compute_expected_enc;
        input [31:0] input_val;
        logic [7:0] b0, b1, b2, b3;
        logic [7:0] r0, r1, r2, r3;
        logic [7:0] mult2_0, mult2_1, mult2_2, mult2_3;
        
        begin
            // Extract bytes
            b0 = input_val[7:0];
            b1 = input_val[15:8];
            b2 = input_val[23:16];
            b3 = input_val[31:24];
            
            // Compute multiplication by 2 in GF(2^8)
            mult2_0 = (b0 << 1) ^ ((b0[7]) ? 8'h1b : 8'h00);
            mult2_1 = (b1 << 1) ^ ((b1[7]) ? 8'h1b : 8'h00);
            mult2_2 = (b2 << 1) ^ ((b2[7]) ? 8'h1b : 8'h00);
            mult2_3 = (b3 << 1) ^ ((b3[7]) ? 8'h1b : 8'h00);
            
            // MixColumns encryption formula
            r0 = mult2_0 ^ b3 ^ b2 ^ b1;
            r1 = b0 ^ mult2_1 ^ b3 ^ b2;
            r2 = b0 ^ b1 ^ mult2_2 ^ b3;
            r3 = b0 ^ b1 ^ b2 ^ mult2_3;
            
            compute_expected_enc = {r3, r2, r1, r0};
        end
    endfunction
    
    // Test scenarios
    initial begin
        logic [31:0] test_input;
        logic [31:0] expected_enc;
        logic [7:0] exp_b0, exp_b1, exp_b2, exp_b3;
        
        // Scenario 1: byte0_distinct - Only byte0 is non-zero
        test_input = 32'h000000AB;
        expected_enc = compute_expected_enc(test_input);
        exp_b0 = expected_enc[7:0];
        exp_b1 = expected_enc[15:8];
        exp_b2 = expected_enc[23:16];
        exp_b3 = expected_enc[31:24];
        check_byte_extraction(test_input, exp_b0, exp_b1, exp_b2, exp_b3, "byte0_distinct");
        
        // Scenario 2: byte3_distinct - Only byte3 is non-zero
        test_input = 32'hCD000000;
        expected_enc = compute_expected_enc(test_input);
        exp_b0 = expected_enc[7:0];
        exp_b1 = expected_enc[15:8];
        exp_b2 = expected_enc[23:16];
        exp_b3 = expected_enc[31:24];
        check_byte_extraction(test_input, exp_b0, exp_b1, exp_b2, exp_b3, "byte3_distinct");
        
        // Scenario 3: all_bytes_distinct - All bytes have different values
        test_input = 32'hA1B2C3D4;
        expected_enc = compute_expected_enc(test_input);
        exp_b0 = expected_enc[7:0];
        exp_b1 = expected_enc[15:8];
        exp_b2 = expected_enc[23:16];
        exp_b3 = expected_enc[31:24];
        check_byte_extraction(test_input, exp_b0, exp_b1, exp_b2, exp_b3, "all_bytes_distinct");
        
        // Additional edge case: all bytes zero
        test_input = 32'h00000000;
        expected_enc = compute_expected_enc(test_input);
        exp_b0 = expected_enc[7:0];
        exp_b1 = expected_enc[15:8];
        exp_b2 = expected_enc[23:16];
        exp_b3 = expected_enc[31:24];
        check_byte_extraction(test_input, exp_b0, exp_b1, exp_b2, exp_b3, "all_zero");
        
        // Additional edge case: all bytes 0xFF
        test_input = 32'hFFFFFFFF;
        expected_enc = compute_expected_enc(test_input);
        exp_b0 = expected_enc[7:0];
        exp_b1 = expected_enc[15:8];
        exp_b2 = expected_enc[23:16];
        exp_b3 = expected_enc[31:24];
        check_byte_extraction(test_input, exp_b0, exp_b1, exp_b2, exp_b3, "all_FF");
        
        // Display success message
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GF_MULT_02 =====
module tb_REQ_GF_MULT_02;
    reg __req_done = 1'b0;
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
    
    // Testbench local function to model aes_mult_02
    function automatic [7:0] model_aes_mult_02(input [7:0] byte_in);
        logic [8:0] shifted;
        shifted = byte_in << 1;
        if (byte_in[7])
            return shifted[7:0] ^ 8'h1b;
        else
            return shifted[7:0];
    endfunction
    
    // Test task for a single byte
    task automatic check_mult_02(input [7:0] test_byte, input string scenario);
        logic [7:0] expected;
        logic [31:0] test_input;
        logic [31:0] actual_enc;
        
        // Build test input: place byte in all 4 positions to verify all bytes
        test_input = {test_byte, test_byte, test_byte, test_byte};
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Check each byte position in mix_out_enc
        expected = model_aes_mult_02(test_byte);
        
        for (int i = 0; i < 4; i++) begin
            actual_enc = (mix_out_enc >> (8*i)) & 8'hFF;
            if (actual_enc !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: byte position %0d: expected %02h, got %02h", 
                       scenario, i, expected, actual_enc); end
            end
        end
        
        // Also verify decryption output is consistent (should be different from enc for non-zero bytes)
        // This is a sanity check that decryption path also works
        if (test_byte != 8'h00) begin
            logic [31:0] dec_out;
            dec_out = mix_out_dec;
            // Just verify dec output is not equal to enc output for non-zero inputs
            if (dec_out == mix_out_enc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: decryption output should differ from encryption for non-zero input", scenario); end
            end
        end
    endtask
    
    initial begin
        // Test 1: operand_msb_clear - MSB is 0
        // Test various values with MSB clear
        check_mult_02(8'h00, "operand_msb_clear");
        check_mult_02(8'h01, "operand_msb_clear");
        check_mult_02(8'h0F, "operand_msb_clear");
        check_mult_02(8'h3C, "operand_msb_clear");
        check_mult_02(8'h55, "operand_msb_clear");
        check_mult_02(8'h7F, "operand_msb_clear");
        
        // Test 2: operand_msb_set - MSB is 1
        // Test various values with MSB set
        check_mult_02(8'h80, "operand_msb_set");
        check_mult_02(8'h81, "operand_msb_set");
        check_mult_02(8'h8F, "operand_msb_set");
        check_mult_02(8'hA5, "operand_msb_set");
        check_mult_02(8'hC3, "operand_msb_set");
        check_mult_02(8'hFF, "operand_msb_set");
        
        // Additional edge cases
        check_mult_02(8'h10, "operand_msb_clear"); // 0x10 -> 0x20
        check_mult_02(8'h40, "operand_msb_clear"); // 0x40 -> 0x80
        check_mult_02(8'hD4, "operand_msb_set");   // 0xD4 -> 0xB3 (AES test vector)
        check_mult_02(8'hBF, "operand_msb_set");   // 0xBF -> 0x65
        
        // All tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_Y2 =====
module tb_REQ_DEC_Y2;
    reg __req_done = 1'b0;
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
    
    // Helper function: GF(2^8) multiplication by 2 (0x02)
    function automatic [7:0] aes_mult_02(input [7:0] a);
        aes_mult_02 = {a[6:0], 1'b0} ^ (a[7] ? 8'h1b : 8'h00);
    endfunction
    
    // Helper function: GF(2^8) multiplication by 4 (0x04)
    function automatic [7:0] aes_mult_04(input [7:0] a);
        aes_mult_04 = aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Helper function: Compute expected y[2] from input column
    function automatic [7:0] expected_y2(input [31:0] mix_in);
        logic [7:0] col [0:3];
        logic [7:0] y0, y1;
        for (int i = 0; i < 4; i++) begin
            col[i] = mix_in[i*8 +: 8];
        end
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        expected_y2 = aes_mult_02(y1 ^ y0);
    endfunction
    
    // Helper function: Extract y[2] from decryption output
    // Based on the spec, mix_out_dec is derived from mix_out_enc and y[0:2]
    // We need to reverse-engineer y[2] from the outputs
    // From the spec: mix_out_dec is derived from mix_out_enc by applying 
    // additional transformation using y[0:2] signals
    // The exact relationship is not fully specified, but we can verify
    // that the decryption output is consistent with the expected y[2]
    // by checking the round-trip property: dec(enc(x)) = x
    // However, for this specific requirement, we need to verify y[2] computation
    // We'll use the known AES inverse MixColumns formula to derive y[2]
    
    // Task to check y[2] for a given input
    task automatic check_y2(input [31:0] test_input, input string scenario);
        logic [7:0] col [0:3];
        logic [7:0] y0, y1, y2_expected;
        logic [7:0] y2_derived;
        logic [31:0] enc_out, dec_out;
        
        // Apply stimulus
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Extract columns
        for (int i = 0; i < 4; i++) begin
            col[i] = test_input[i*8 +: 8];
        end
        
        // Compute expected y[2] using the formula from spec
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2_expected = aes_mult_02(y1 ^ y0);
        
        // Derive y[2] from the DUT outputs
        // The decryption output is: mix_out_dec = mix_out_enc ^ {y[2], y[2], y[2], y[2]} 
        // (based on typical AES inverse MixColumns implementation)
        // Actually, from the spec: "mix_out_dec is derived from mix_out_enc by 
        // applying an additional transformation using the y[0:2] signals"
        // The typical implementation is:
        // mix_out_dec[31:24] = mix_out_enc[31:24] ^ y[2]
        // mix_out_dec[23:16] = mix_out_enc[23:16] ^ y[2]
        // mix_out_dec[15:8]  = mix_out_enc[15:8]  ^ y[2]
        // mix_out_dec[7:0]   = mix_out_enc[7:0]   ^ y[2]
        // Therefore: y[2] = mix_out_enc[7:0] ^ mix_out_dec[7:0]
        y2_derived = mix_out_enc[7:0] ^ mix_out_dec[7:0];
        
        // Check if derived y[2] matches expected
        if (y2_derived !== y2_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s scenario mismatch: input=%h, expected y2=%h, derived y2=%h", 
                   scenario, test_input, y2_expected, y2_derived); end
        end
        
        // Also verify that all bytes of mix_out_dec are consistent with y[2]
        for (int i = 0; i < 4; i++) begin
            logic [7:0] byte_enc, byte_dec;
            byte_enc = mix_out_enc[i*8 +: 8];
            byte_dec = mix_out_dec[i*8 +: 8];
            if ((byte_enc ^ byte_dec) !== y2_expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] %s scenario byte %0d inconsistency: enc=%h, dec=%h, expected y2=%h", 
                       scenario, i, byte_enc, byte_dec, y2_expected); end
            end
        end
        
        $display("INFO: [REQ_DEC_Y2] %s scenario passed: input=%h, y2=%h", scenario, test_input, y2_expected);
    endtask
    
    // Test procedure
    initial begin
        // Test scenario: y0_y1_distinct
        // Choose input where y0 != y1
        // y0 = aes_mult_04(col[0] ^ col[2])
        // y1 = aes_mult_04(col[1] ^ col[3])
        // Need col[0]^col[2] != col[1]^col[3]
        // Example: col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x04
        // col[0]^col[2] = 0x02, col[1]^col[3] = 0x06 -> distinct
        check_y2(32'h04030201, "y0_y1_distinct");
        
        // Another distinct case with different values
        check_y2(32'hA5C3B1D4, "y0_y1_distinct");
        
        // Test scenario: y0_y1_same
        // Need col[0]^col[2] == col[1]^col[3]
        // Example: col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x00
        // col[0]^col[2] = 0x02, col[1]^col[3] = 0x02 -> same
        check_y2(32'h00030201, "y0_y1_same");
        
        // Another same case
        check_y2(32'hFF00FF00, "y0_y1_same");
        
        // Edge case: all zeros
        check_y2(32'h00000000, "y0_y1_same");
        
        // Edge case: all ones
        check_y2(32'hFFFFFFFF, "y0_y1_same");
        
        // Edge case: alternating pattern
        check_y2(32'hAA55AA55, "y0_y1_distinct");
        
        $display("PASS: [REQ_DEC_Y2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
    reg __req_done = 1'b0;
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
    
    // Testbench local functions for AES GF(2^8) operations
    function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] gf_mult_04(input logic [7:0] a);
        return gf_mult_02(gf_mult_02(a));
    endfunction
    
    // Reference model for inverse MixColumns
    function automatic logic [31:0] ref_mix_out_dec(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] y0, y1, y2;
        logic [7:0] enc_col [4];
        logic [31:0] enc_result;
        logic [31:0] dec_result;
        
        // Extract bytes
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Compute encryption output first (reference)
        enc_col[0] = gf_mult_02(col[0]) ^ gf_mult_02(col[1]) ^ col[1] ^ col[2] ^ col[3];
        enc_col[1] = col[0] ^ gf_mult_02(col[1]) ^ gf_mult_02(col[2]) ^ col[2] ^ col[3];
        enc_col[2] = col[0] ^ col[1] ^ gf_mult_02(col[2]) ^ gf_mult_02(col[3]) ^ col[3];
        enc_col[3] = gf_mult_02(col[0]) ^ col[0] ^ col[1] ^ col[2] ^ gf_mult_02(col[3]);
        
        enc_result = {enc_col[3], enc_col[2], enc_col[1], enc_col[0]};
        
        // Compute decryption correction values
        y0 = gf_mult_04(col[0] ^ col[2]);
        y1 = gf_mult_04(col[1] ^ col[3]);
        y2 = gf_mult_02(y0 ^ y1);
        
        // Apply correction to encryption output
        dec_result[31:24] = enc_result[31:24] ^ y0 ^ y2;
        dec_result[23:16] = enc_result[23:16] ^ y1 ^ y2;
        dec_result[15:8]  = enc_result[15:8]  ^ y0 ^ y2;
        dec_result[7:0]   = enc_result[7:0]   ^ y1 ^ y2;
        
        return dec_result;
    endfunction
    
    // Task to check decryption output
    task automatic check_dec(input logic [31:0] stimulus, input string scenario);
        logic [31:0] expected;
        expected = ref_mix_out_dec(stimulus);
        #1; // Small delay for combinational settling
        if (mix_out_dec !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_dec mismatch. Expected %h, got %h", 
                   scenario, expected, mix_out_dec); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: dec_zero_input
        mix_in = 32'h00000000;
        #1;
        if (mix_out_dec !== 32'h00000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_zero_input: Expected 0, got %h", mix_out_dec); end
        end
        
        // Test 2: dec_input_nonzero - simple nonzero value
        mix_in = 32'h01020304;
        check_dec(mix_in, "dec_input_nonzero");
        
        // Test 3: dec_all_bytes_distinct - all bytes different
        mix_in = 32'h0A1B2C3D;
        check_dec(mix_in, "dec_all_bytes_distinct");
        
        // Test 4: dec_y0_y1_distinct - ensure y0 and y1 are distinct
        // Choose values where col0^col2 != col1^col3
        mix_in = 32'h12345678;
        check_dec(mix_in, "dec_y0_y1_distinct");
        
        // Additional edge cases
        // Test with maximum values
        mix_in = 32'hFFFFFFFF;
        check_dec(mix_in, "dec_all_ones");
        
        // Test with alternating pattern
        mix_in = 32'hAA55AA55;
        check_dec(mix_in, "dec_alternating");
        
        // Test with single byte set
        mix_in = 32'h000000FF;
        check_dec(mix_in, "dec_single_byte");
        
        // Test with random values
        mix_in = 32'hDEADBEEF;
        check_dec(mix_in, "dec_random1");
        
        mix_in = 32'h13579BDF;
        check_dec(mix_in, "dec_random2");
        
        // Verify encryption output is also correct for these inputs
        // (implicitly verified through decryption reference model)
        
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected X/Z values
    always @(mix_in) begin
        if (mix_in === 32'hX || mix_in === 32'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Input contains X/Z values"); end
        end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_BYTE_EXTRACTION u_REQ_BYTE_EXTRACTION();
    tb_REQ_GF_MULT_02 u_REQ_GF_MULT_02();
    tb_REQ_DEC_Y2 u_REQ_DEC_Y2();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_BYTE_EXTRACTION.__req_done && u_REQ_GF_MULT_02.__req_done && u_REQ_DEC_Y2.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
