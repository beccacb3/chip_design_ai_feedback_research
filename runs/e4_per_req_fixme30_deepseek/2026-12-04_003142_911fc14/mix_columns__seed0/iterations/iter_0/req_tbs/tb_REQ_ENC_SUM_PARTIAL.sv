`timescale 1ns/1ps

module tb_REQ_ENC_SUM_PARTIAL;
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
    
    // Task to check sum_p[j] for a given input
    task check_sum_p;
        input [31:0] test_input;
        input int j;
        input string scenario_name;
        logic [7:0] col [4];
        logic [7:0] expected_sum;
        logic [7:0] actual_sum;
        logic [31:0] enc_out;
        
        begin
            // Extract columns
            for (int i = 0; i < 4; i++) begin
                col[i] = test_input[i*8 +: 8];
            end
            
            // Compute expected sum_p[j] = XOR of all columns except j
            expected_sum = 8'h00;
            for (int i = 0; i < 4; i++) begin
                if (i != j) begin
                    expected_sum ^= col[i];
                end
            end
            
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Extract actual sum_p[j] from mix_out_enc
            // mix_out_enc[j] = col[j] ^ sum_p[j] (from AES MixColumns)
            // Therefore sum_p[j] = mix_out_enc[j] ^ col[j]
            enc_out = mix_out_enc;
            actual_sum = enc_out[j*8 +: 8] ^ col[j];
            
            // Check
            if (actual_sum !== expected_sum) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: sum_p[%0d] mismatch. Expected %02h, got %02h (input=%08h)",
                       scenario_name, j, expected_sum, actual_sum, test_input);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Test 1: sum_p0_nonzero - col[0] excluded, other columns non-zero
        check_sum_p(32'hA5_3C_7F_12, 0, "sum_p0_nonzero");
        
        // Test 2: sum_p0_zero - col[0] excluded, other columns XOR to zero
        check_sum_p(32'h00_5A_5A_00, 0, "sum_p0_zero");
        
        // Test 3: sum_p3_nonzero - col[3] excluded, other columns non-zero
        check_sum_p(32'h12_34_56_78, 3, "sum_p3_nonzero");
        
        // Test 4: sum_p3_zero - col[3] excluded, other columns XOR to zero
        check_sum_p(32'hAB_CD_CD_AB, 3, "sum_p3_zero");
        
        // Additional edge cases for robustness
        // All zeros
        check_sum_p(32'h00000000, 0, "all_zero_p0");
        check_sum_p(32'h00000000, 3, "all_zero_p3");
        
        // All ones
        check_sum_p(32'hFFFFFFFF, 0, "all_ones_p0");
        check_sum_p(32'hFFFFFFFF, 3, "all_ones_p3");
        
        // Random patterns
        check_sum_p(32'hDE_AD_BE_EF, 0, "random_p0");
        check_sum_p(32'hDE_AD_BE_EF, 3, "random_p3");
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
