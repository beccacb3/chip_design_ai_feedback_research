`timescale 1ns/1ps

module tb_REQ_ENC_MIXCOLUMNS;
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
                    $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: byte %0d mismatch. Expected %02h, got %02h", 
                           scenario, j, expected_enc[j], mix_out_enc[j*8 +: 8]);
                end
            end
            
            // Also verify decryption output is not affected (basic sanity check)
            if (mix_out_dec === 32'hxxxxxxxx) begin
                $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: decryption output is undefined", scenario);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100;
        $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Testbench timeout");
    end

endmodule
