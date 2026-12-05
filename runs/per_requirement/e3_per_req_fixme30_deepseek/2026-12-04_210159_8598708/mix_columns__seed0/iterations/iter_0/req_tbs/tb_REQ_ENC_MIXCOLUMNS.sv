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
    logic [7:0] sum_p [0:3];
    logic [7:0] mult_02_result;
    logic [7:0] mult_04_result;
    
    // Function: AES multiplication by 2 in GF(2^8)
    function automatic [7:0] aes_mult_02(input [7:0] a);
        logic [8:0] temp;
        begin
            temp = a << 1;
            if (a[7])
                temp = temp ^ 9'h11B;
            aes_mult_02 = temp[7:0];
        end
    endfunction
    
    // Function: AES multiplication by 4 in GF(2^8)
    function automatic [7:0] aes_mult_04(input [7:0] a);
        begin
            aes_mult_04 = aes_mult_02(aes_mult_02(a));
        end
    endfunction
    
    // Task: Check encryption output for given input
    task check_enc_output;
        input [31:0] test_input;
        input [127:0] test_id;
        begin
            // Extract columns
            for (int i = 0; i < 4; i++) begin
                col[i] = test_input[i*8 +: 8];
            end
            
            // Compute expected encryption output
            for (int j = 0; j < 4; j++) begin
                // Compute sum_p[j] = XOR of all columns except col[j]
                sum_p[j] = 8'h00;
                for (int k = 0; k < 4; k++) begin
                    if (k != j)
                        sum_p[j] ^= col[k];
                end
                
                // Compute expected: aes_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j]
                mult_02_result = aes_mult_02(col[j] ^ col[(j+3)%4]);
                expected_enc[j] = mult_02_result ^ sum_p[j];
            end
            
            // Apply stimulus
            mix_in = test_input;
            #1; // Small delay for combinational logic to settle
            
            // Check each byte of mix_out_enc
            for (int j = 0; j < 4; j++) begin
                if (mix_out_enc[j*8 +: 8] !== expected_enc[j]) begin
                    $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Test %0d byte %0d mismatch: expected %02h, got %02h", 
                           test_id, j, expected_enc[j], mix_out_enc[j*8 +: 8]);
                end
            end
        end
    endtask
    
    // Initial block for test execution
    initial begin
        // Test 1: byte0_input_nonzero - byte0 is non-zero, others zero
        $display("Running test: byte0_input_nonzero");
        check_enc_output(32'h000000A5, 1);
        
        // Test 2: byte3_input_nonzero - byte3 is non-zero, others zero
        $display("Running test: byte3_input_nonzero");
        check_enc_output(32'hA5000000, 2);
        
        // Test 3: all_bytes_distinct - all bytes have distinct non-zero values
        $display("Running test: all_bytes_distinct");
        check_enc_output(32'h1F3C5A7E, 3);
        
        // Additional edge cases for thorough coverage
        // Test 4: All bytes zero
        $display("Running test: all_zero");
        check_enc_output(32'h00000000, 4);
        
        // Test 5: All bytes 0xFF
        $display("Running test: all_FF");
        check_enc_output(32'hFFFFFFFF, 5);
        
        // Test 6: Alternating pattern
        $display("Running test: alternating");
        check_enc_output(32'hAA55AA55, 6);
        
        // Test 7: Random pattern
        $display("Running test: random_pattern");
        check_enc_output(32'h12345678, 7);
        
        // Test 8: Another random pattern
        $display("Running test: random_pattern2");
        check_enc_output(32'h9ABCDEF0, 8);
        
        // All tests passed
        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Testbench timeout");
    end

endmodule
