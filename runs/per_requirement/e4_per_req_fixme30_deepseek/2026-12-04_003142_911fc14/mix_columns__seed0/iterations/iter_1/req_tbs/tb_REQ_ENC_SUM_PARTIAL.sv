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
        input integer j;
        input integer scenario_id;
        logic [7:0] col [0:3];
        logic [7:0] expected_sum;
        logic [7:0] actual_sum;
        logic [31:0] enc_out;
        logic [7:0] col_j;
        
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
            col_j = col[j];
            actual_sum = enc_out[j*8 +: 8] ^ col_j;
            
            // Check
            if (actual_sum !== expected_sum) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] scenario %0d: sum_p[%0d] mismatch. Expected %02h, got %02h (input=%08h)",
                       scenario_id, j, expected_sum, actual_sum, test_input);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Test 1: sum_p0_nonzero - col[0] excluded, other columns non-zero
        check_sum_p(32'hA5_3C_7F_12, 0, 1);
        
        // Test 2: sum_p0_zero - col[0] excluded, other columns XOR to zero
        check_sum_p(32'h00_5A_5A_00, 0, 2);
        
        // Test 3: sum_p3_nonzero - col[3] excluded, other columns non-zero
        check_sum_p(32'h12_34_56_78, 3, 3);
        
        // Test 4: sum_p3_zero - col[3] excluded, other columns XOR to zero
        check_sum_p(32'hAB_CD_CD_AB, 3, 4);
        
        // Additional edge cases for robustness
        // All zeros
        check_sum_p(32'h00000000, 0, 5);
        check_sum_p(32'h00000000, 3, 6);
        
        // All ones
        check_sum_p(32'hFFFFFFFF, 0, 7);
        check_sum_p(32'hFFFFFFFF, 3, 8);
        
        // Random patterns
        check_sum_p(32'hDE_AD_BE_EF, 0, 9);
        check_sum_p(32'hDE_AD_BE_EF, 3, 10);
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
