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
    logic [7:0] temp_xor;
    
    // Function: AES multiplication by 2 in GF(2^8)
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = {a[6:0], 1'b0};
            if (a[7]) result = result ^ 8'h1b;
            aes_mult_02 = result;
        end
    endfunction
    
    // Function: AES multiplication by 4 in GF(2^8)
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = aes_mult_02(a);
            aes_mult_04 = aes_mult_02(temp);
        end
    endfunction
    
    // Task: Check encryption output for current input
    task automatic check_encryption;
        input [31:0] test_input;
        string scenario_name;
        begin
            // Extract bytes
            for (int i = 0; i < 4; i++) begin
                col[i] = test_input[i*8 +: 8];
            end
            
            // Compute expected encryption output
            for (int j = 0; j < 4; j++) begin
                // Compute sum_p[j] = XOR of all columns except col[j]
                sum_p[j] = 8'h00;
                for (int k = 0; k < 4; k++) begin
                    if (k != j) sum_p[j] = sum_p[j] ^ col[k];
                end
                
                // Compute expected output byte
                temp_xor = col[j] ^ col[(j+3)%4];
                mult_02_result = aes_mult_02(temp_xor);
                expected_enc[j] = mult_02_result ^ sum_p[j];
            end
            
            // Check each byte of encryption output
            for (int j = 0; j < 4; j++) begin
                if (mix_out_enc[j*8 +: 8] !== expected_enc[j]) begin
                    $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: mix_out_enc byte %0d mismatch. Expected %02h, got %02h (input=%08h)",
                           scenario_name, j, expected_enc[j], mix_out_enc[j*8 +: 8], test_input);
                end
            end
        end
    endtask
    
    // Task: Run a test scenario
    task automatic run_scenario;
        input [31:0] test_input;
        string scenario_name;
        begin
            // Apply stimulus
            mix_in = test_input;
            #10; // Wait for combinational logic to settle
            
            // Check encryption output
            check_encryption(test_input, scenario_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Scenario 1: byte0_input_nonzero
        // Test with byte0 non-zero, other bytes zero
        run_scenario(32'h00000001, "byte0_input_nonzero");
        run_scenario(32'h000000FF, "byte0_input_nonzero");
        run_scenario(32'h000000A5, "byte0_input_nonzero");
        
        // Scenario 2: byte3_input_nonzero
        // Test with byte3 non-zero, other bytes zero
        run_scenario(32'h01000000, "byte3_input_nonzero");
        run_scenario(32'hFF000000, "byte3_input_nonzero");
        run_scenario(32'hA5000000, "byte3_input_nonzero");
        
        // Scenario 3: all_bytes_distinct
        // Test with all bytes having distinct non-zero values
        run_scenario(32'h01020304, "all_bytes_distinct");
        run_scenario(32'h0F1E2D3C, "all_bytes_distinct");
        run_scenario(32'hA5C3E1F0, "all_bytes_distinct");
        run_scenario(32'h12345678, "all_bytes_distinct");
        run_scenario(32'hDEADBEEF, "all_bytes_distinct");
        
        // Additional edge cases
        // All zeros
        run_scenario(32'h00000000, "all_zero");
        // All ones
        run_scenario(32'hFFFFFFFF, "all_ones");
        // Alternating pattern
        run_scenario(32'hAA55AA55, "alternating");
        
        // If we get here, all checks passed
        $display("PASS: [REQ_ENC_MIXCOLUMNS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] Testbench timeout");
    end

endmodule
