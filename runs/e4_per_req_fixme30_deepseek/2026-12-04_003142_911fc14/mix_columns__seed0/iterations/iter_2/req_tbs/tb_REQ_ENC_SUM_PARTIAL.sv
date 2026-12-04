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
    
    // AES GF(2^8) multiplication by 2
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = {a[6:0], 1'b0};
            if (a[7]) result ^= 8'h1B;
            return result;
        end
    endfunction
    
    // AES GF(2^8) multiplication by 3 (2*x ^ x)
    function automatic logic [7:0] aes_mult_03(input logic [7:0] a);
        return aes_mult_02(a) ^ a;
    endfunction
    
    // Task to check encryption output for a given input
    task check_enc;
        input [31:0] test_input;
        input integer scenario_id;
        logic [7:0] col [0:3];
        logic [7:0] expected_out [0:3];
        logic [7:0] actual_out [0:3];
        
        begin
            // Extract columns
            for (int i = 0; i < 4; i++) begin
                col[i] = test_input[i*8 +: 8];
            end
            
            // Compute expected encryption output using AES MixColumns formula
            expected_out[0] = aes_mult_02(col[0]) ^ aes_mult_03(col[1]) ^ col[2] ^ col[3];
            expected_out[1] = col[0] ^ aes_mult_02(col[1]) ^ aes_mult_03(col[2]) ^ col[3];
            expected_out[2] = col[0] ^ col[1] ^ aes_mult_02(col[2]) ^ aes_mult_03(col[3]);
            expected_out[3] = aes_mult_03(col[0]) ^ col[1] ^ col[2] ^ aes_mult_02(col[3]);
            
            // Apply stimulus
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Extract actual output bytes
            for (int i = 0; i < 4; i++) begin
                actual_out[i] = mix_out_enc[i*8 +: 8];
            end
            
            // Check each byte
            for (int i = 0; i < 4; i++) begin
                if (actual_out[i] !== expected_out[i]) begin
                    $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] scenario %0d: output byte %0d mismatch. Expected %02h, got %02h (input=%08h)",
                           scenario_id, i, expected_out[i], actual_out[i], test_input);
                end
            end
        end
    endtask
    
    // Test scenarios covering sum_p0_nonzero, sum_p0_zero, sum_p3_nonzero, sum_p3_zero
    initial begin
        // Test 1: sum_p0_nonzero - col[0] excluded, other columns non-zero
        check_enc(32'hA5_3C_7F_12, 1);
        
        // Test 2: sum_p0_zero - col[0] excluded, other columns XOR to zero
        check_enc(32'h00_5A_5A_00, 2);
        
        // Test 3: sum_p3_nonzero - col[3] excluded, other columns non-zero
        check_enc(32'h12_34_56_78, 3);
        
        // Test 4: sum_p3_zero - col[3] excluded, other columns XOR to zero
        check_enc(32'hAB_CD_CD_AB, 4);
        
        // Additional edge cases for robustness
        // All zeros
        check_enc(32'h00000000, 5);
        
        // All ones
        check_enc(32'hFFFFFFFF, 6);
        
        // Random patterns
        check_enc(32'hDE_AD_BE_EF, 7);
        check_enc(32'h01_23_45_67, 8);
        check_enc(32'h89_AB_CD_EF, 9);
        check_enc(32'hFE_DC_BA_98, 10);
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
