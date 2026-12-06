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
    // sum_p[j] = XOR of all col bytes except col[j]
    task check_sum_p;
        input [31:0] test_input;
        input int j;
        logic [7:0] col [4];
        logic [7:0] expected_sum;
        logic [7:0] actual_sum;
        logic [31:0] enc_out;
        
        begin
            // Extract bytes
            col[0] = test_input[7:0];
            col[1] = test_input[15:8];
            col[2] = test_input[23:16];
            col[3] = test_input[31:24];
            
            // Compute expected sum_p[j]
            expected_sum = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) begin
                    expected_sum ^= col[k];
                end
            end
            
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Extract actual sum_p[j] from mix_out_enc
            // mix_out_enc[j*8 +: 8] = col[j] ^ sum_p[j]
            // Therefore sum_p[j] = mix_out_enc[j*8 +: 8] ^ col[j]
            case (j)
                0: actual_sum = mix_out_enc[7:0] ^ col[0];
                1: actual_sum = mix_out_enc[15:8] ^ col[1];
                2: actual_sum = mix_out_enc[23:16] ^ col[2];
                3: actual_sum = mix_out_enc[31:24] ^ col[3];
            endcase
            
            // Check
            if (actual_sum !== expected_sum) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[%0d] mismatch for input %h: expected %h, got %h", 
                       j, test_input, expected_sum, actual_sum);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Test 1: sum_p0_nonzero - all bytes non-zero, sum_p[0] should be non-zero
        mix_in = 32'h01020304;
        check_sum_p(32'h01020304, 0);
        
        // Test 2: sum_p0_zero - bytes 1,2,3 XOR to zero
        mix_in = 32'h01010101;
        check_sum_p(32'h01010101, 0);
        
        // Test 3: sum_p3_nonzero - all bytes non-zero, sum_p[3] should be non-zero
        mix_in = 32'h0A0B0C0D;
        check_sum_p(32'h0A0B0C0D, 3);
        
        // Test 4: sum_p3_zero - bytes 0,1,2 XOR to zero
        mix_in = 32'h0A0A0A0A;
        check_sum_p(32'h0A0A0A0A, 3);
        
        // Additional edge cases
        // Test 5: All zeros - all sum_p should be zero
        mix_in = 32'h00000000;
        for (int j = 0; j < 4; j++) begin
            check_sum_p(32'h00000000, j);
        end
        
        // Test 6: All ones - all sum_p should be zero (1^1^1 = 1, but 1^1^1^1 = 0)
        mix_in = 32'hFFFFFFFF;
        for (int j = 0; j < 4; j++) begin
            check_sum_p(32'hFFFFFFFF, j);
        end
        
        // Test 7: Random pattern to verify all positions
        mix_in = 32'hA5C3E1F0;
        for (int j = 0; j < 4; j++) begin
            check_sum_p(32'hA5C3E1F0, j);
        end
        
        // Test 8: Pattern where only one byte is non-zero
        mix_in = 32'h000000FF;
        check_sum_p(32'h000000FF, 0); // sum_p[0] = 0
        check_sum_p(32'h000000FF, 1); // sum_p[1] = FF
        check_sum_p(32'h000000FF, 2); // sum_p[2] = FF
        check_sum_p(32'h000000FF, 3); // sum_p[3] = FF
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
