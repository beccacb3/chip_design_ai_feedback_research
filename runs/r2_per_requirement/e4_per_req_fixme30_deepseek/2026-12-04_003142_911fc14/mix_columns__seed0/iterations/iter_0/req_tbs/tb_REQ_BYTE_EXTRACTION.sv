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
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte0 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte0, actual_byte0);
            end
            
            // Verify byte1
            actual_byte1 = mix_out_enc[15:8];
            if (actual_byte1 !== expected_byte1) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte1 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte1, actual_byte1);
            end
            
            // Verify byte2
            actual_byte2 = mix_out_enc[23:16];
            if (actual_byte2 !== expected_byte2) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte2 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte2, actual_byte2);
            end
            
            // Verify byte3 (MSB)
            actual_byte3 = mix_out_enc[31:24];
            if (actual_byte3 !== expected_byte3) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] %s: byte3 mismatch. Expected %02h, got %02h", 
                       scenario_name, expected_byte3, actual_byte3);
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
        $finish;
    end

endmodule
