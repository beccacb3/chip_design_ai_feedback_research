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
    
    // Test helper function to extract byte
    function automatic logic [7:0] get_byte(input logic [31:0] word, input int index);
        case (index)
            0: get_byte = word[7:0];
            1: get_byte = word[15:8];
            2: get_byte = word[23:16];
            3: get_byte = word[31:24];
        endcase
    endfunction
    
    // Test helper function to compute expected sum_p[j]
    function automatic logic [7:0] compute_sum_p(input logic [31:0] input_word, input int j);
        logic [7:0] col [4];
        logic [7:0] sum;
        begin
            for (int i = 0; i < 4; i++) begin
                col[i] = get_byte(input_word, i);
            end
            sum = 8'h00;
            for (int i = 0; i < 4; i++) begin
                if (i != j) begin
                    sum = sum ^ col[i];
                end
            end
            compute_sum_p = sum;
        end
    endfunction
    
    // Test task to verify sum_p[j] for a given input
    task automatic check_sum_p(input logic [31:0] test_input, input int j, input string scenario);
        logic [7:0] expected_sum;
        logic [7:0] actual_sum;
        begin
            // Drive input
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Compute expected sum_p[j] from input
            expected_sum = compute_sum_p(test_input, j);
            
            // Extract actual sum_p[j] from mix_out_enc
            // mix_out_enc[j] = col[j] ^ sum_p[j] (from AES MixColumns)
            // Therefore sum_p[j] = mix_out_enc[j] ^ col[j]
            actual_sum = get_byte(mix_out_enc, j) ^ get_byte(test_input, j);
            
            if (actual_sum !== expected_sum) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: sum_p[%0d] mismatch. Expected 0x%02h, got 0x%02h (input=0x%08h)", 
                       scenario, j, expected_sum, actual_sum, test_input);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Test 1: sum_p0_nonzero - sum_p[0] should be nonzero
        // Choose input where col[1]^col[2]^col[3] != 0
        mix_in = 32'h00_01_02_03; // col[0]=0x03, col[1]=0x02, col[2]=0x01, col[3]=0x00
        // sum_p[0] = 0x02 ^ 0x01 ^ 0x00 = 0x03 (nonzero)
        check_sum_p(32'h00_01_02_03, 0, "sum_p0_nonzero");
        
        // Test 2: sum_p0_zero - sum_p[0] should be zero
        // Choose input where col[1]^col[2]^col[3] = 0
        mix_in = 32'h00_01_01_00; // col[0]=0x00, col[1]=0x01, col[2]=0x01, col[3]=0x00
        // sum_p[0] = 0x01 ^ 0x01 ^ 0x00 = 0x00 (zero)
        check_sum_p(32'h00_01_01_00, 0, "sum_p0_zero");
        
        // Test 3: sum_p3_nonzero - sum_p[3] should be nonzero
        // Choose input where col[0]^col[1]^col[2] != 0
        mix_in = 32'h01_02_03_04; // col[0]=0x04, col[1]=0x03, col[2]=0x02, col[3]=0x01
        // sum_p[3] = 0x04 ^ 0x03 ^ 0x02 = 0x05 (nonzero)
        check_sum_p(32'h01_02_03_04, 3, "sum_p3_nonzero");
        
        // Test 4: sum_p3_zero - sum_p[3] should be zero
        // Choose input where col[0]^col[1]^col[2] = 0
        mix_in = 32'h01_01_00_00; // col[0]=0x00, col[1]=0x00, col[2]=0x01, col[3]=0x01
        // sum_p[3] = 0x00 ^ 0x00 ^ 0x01 = 0x01 (nonzero) - need different input
        // Try: col[0]=0x01, col[1]=0x01, col[2]=0x00 -> sum_p[3] = 0x01^0x01^0x00 = 0x00
        check_sum_p(32'h00_01_01_00, 3, "sum_p3_zero");
        
        // Additional edge cases
        // Test all zeros
        check_sum_p(32'h00_00_00_00, 0, "all_zero_p0");
        check_sum_p(32'h00_00_00_00, 3, "all_zero_p3");
        
        // Test all ones
        check_sum_p(32'hFF_FF_FF_FF, 0, "all_ones_p0");
        check_sum_p(32'hFF_FF_FF_FF, 3, "all_ones_p3");
        
        // Test random patterns
        check_sum_p(32'hA5_5A_3C_C3, 0, "random_p0");
        check_sum_p(32'hA5_5A_3C_C3, 3, "random_p3");
        check_sum_p(32'h0F_F0_FF_00, 0, "random2_p0");
        check_sum_p(32'h0F_F0_FF_00, 3, "random2_p3");
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
