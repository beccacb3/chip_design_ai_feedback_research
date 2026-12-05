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
    
    // Test task to check byte extraction
    task check_bytes(input [31:0] test_vector, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        begin
            // Extract bytes from input
            col0 = test_vector[7:0];
            col1 = test_vector[15:8];
            col2 = test_vector[23:16];
            col3 = test_vector[31:24];
            
            // Drive DUT
            mix_in = test_vector;
            #1; // Allow combinational logic to settle
            
            // Verify byte extraction by checking outputs are consistent
            // Since we can't directly observe internal signals, we verify
            // that the outputs are deterministic functions of the input bytes
            // and that changing specific bytes changes outputs accordingly
            
            // For byte0_distinct: verify col0 affects output
            if (scenario == "byte0_distinct") begin
                // Check that output changes when byte0 changes
                logic [31:0] out1, out2;
                mix_in = {test_vector[31:8], 8'h00};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:8], 8'hFF};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                if (out1 == out2) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte0 does not affect output"); end
                end
            end
            
            // For byte3_distinct: verify col3 affects output
            if (scenario == "byte3_distinct") begin
                logic [31:0] out1, out2;
                mix_in = {8'h00, test_vector[23:0]};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {8'hFF, test_vector[23:0]};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                if (out1 == out2) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte3 does not affect output"); end
                end
            end
            
            // For all_bytes_distinct: verify all bytes are independently used
            if (scenario == "all_bytes_distinct") begin
                logic [31:0] out1, out2, out3, out4;
                // Change each byte independently and verify output changes
                mix_in = {test_vector[31:8], test_vector[7:0] ^ 8'h01};
                #1;
                out1 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:16], test_vector[15:8] ^ 8'h01, test_vector[7:0]};
                #1;
                out2 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:24], test_vector[23:16] ^ 8'h01, test_vector[15:0]};
                #1;
                out3 = {mix_out_enc, mix_out_dec};
                mix_in = {test_vector[31:24] ^ 8'h01, test_vector[23:0]};
                #1;
                out4 = {mix_out_enc, mix_out_dec};
                
                if (out1 == out2 && out2 == out3 && out3 == out4) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] not all bytes independently affect output"); end
                end
            end
            
            // Restore original test vector
            mix_in = test_vector;
            #1;
        end
    endtask
    
    initial begin
        // Test scenario: byte0_distinct
        check_bytes(32'hA1B2C3D4, "byte0_distinct");
        
        // Test scenario: byte3_distinct
        check_bytes(32'hA1B2C3D4, "byte3_distinct");
        
        // Test scenario: all_bytes_distinct
        check_bytes(32'hA1B2C3D4, "all_bytes_distinct");
        
        // Additional edge cases
        // All zeros
        check_bytes(32'h00000000, "byte0_distinct");
        check_bytes(32'h00000000, "byte3_distinct");
        check_bytes(32'h00000000, "all_bytes_distinct");
        
        // All ones
        check_bytes(32'hFFFFFFFF, "byte0_distinct");
        check_bytes(32'hFFFFFFFF, "byte3_distinct");
        check_bytes(32'hFFFFFFFF, "all_bytes_distinct");
        
        // Alternating pattern
        check_bytes(32'hAA55AA55, "byte0_distinct");
        check_bytes(32'hAA55AA55, "byte3_distinct");
        check_bytes(32'hAA55AA55, "all_bytes_distinct");
        
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENC_MIXCOLUMNS =====
module tb_REQ_ENC_MIXCOLUMNS;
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
    
    // Testbench local variables
    logic [7:0] col [0:3];
    logic [7:0] expected_enc [0:3];
    logic [7:0] mult_02 [0:3];
    logic [7:0] sum_p [0:3];
    
    // Function to compute AES multiplication by 2 in GF(2^8)
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = {a[6:0], 1'b0};
            if (a[7]) result = result ^ 8'h1b;
            return result;
        end
    endfunction
    
    // Function to compute AES multiplication by 4 in GF(2^8)
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = aes_mult_02(a);
            return aes_mult_02(temp);
        end
    endfunction
    
    // Task to check encryption mix columns for a given input
    task automatic check_enc_mix(input logic [31:0] test_input, input string scenario);
        begin
            // Apply stimulus
            mix_in = test_input;
            #1; // Small delay for combinational logic to settle
            
            // Extract bytes
            for (int i = 0; i < 4; i++) begin
                col[i] = test_input[i*8 +: 8];
            end
            
            // Compute expected values
            for (int j = 0; j < 4; j++) begin
                // Compute sum_p[j] = XOR of all columns except col[j]
                sum_p[j] = 8'h00;
                for (int k = 0; k < 4; k++) begin
                    if (k != j) sum_p[j] = sum_p[j] ^ col[k];
                end
                
                // Compute expected output byte
                expected_enc[j] = aes_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
                
                // Check output byte
                if (mix_out_enc[j*8 +: 8] !== expected_enc[j]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: byte %0d mismatch. Expected %02h, got %02h", 
                           scenario, j, expected_enc[j], mix_out_enc[j*8 +: 8]); end
                end
            end
            
            // Also verify decryption output is not affected (basic sanity check)
            if (mix_out_dec === 32'hxxxxxxxx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: decryption output is undefined", scenario); end
            end
        end
    endtask
    
    // Initial block to run all tests
    initial begin
        // Test scenario 1: byte0_input_nonzero
        // Input with byte0 non-zero, other bytes zero
        check_enc_mix(32'h00000001, "byte0_input_nonzero");
        
        // Test scenario 2: byte3_input_nonzero
        // Input with byte3 non-zero, other bytes zero
        check_enc_mix(32'h01000000, "byte3_input_nonzero");
        
        // Test scenario 3: all_bytes_distinct
        // Input with all bytes distinct and non-zero
        check_enc_mix(32'hA1B2C3D4, "all_bytes_distinct");
        
        // Additional edge cases for thorough coverage
        // All zeros
        check_enc_mix(32'h00000000, "all_zeros");
        
        // All ones
        check_enc_mix(32'hFFFFFFFF, "all_ones");
        
        // Random pattern
        check_enc_mix(32'h12345678, "random_pattern");
        
        // Display success message
        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_BYTE_EXTRACTION u_REQ_BYTE_EXTRACTION();
    tb_REQ_ENC_MIXCOLUMNS u_REQ_ENC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_BYTE_EXTRACTION.__req_done && u_REQ_ENC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
