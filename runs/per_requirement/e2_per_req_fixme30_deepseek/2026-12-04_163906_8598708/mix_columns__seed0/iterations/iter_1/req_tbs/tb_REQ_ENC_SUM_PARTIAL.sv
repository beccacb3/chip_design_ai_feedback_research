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
            if (a[7]) result = result ^ 8'h1B;
            aes_mult_02 = result;
        end
    endfunction
    
    // AES GF(2^8) multiplication by 3 (2 ^ 1)
    function automatic logic [7:0] aes_mult_03(input logic [7:0] a);
        aes_mult_03 = aes_mult_02(a) ^ a;
    endfunction
    
    // Extract byte from word
    function automatic logic [7:0] get_byte(input logic [31:0] word, input int index);
        case (index)
            0: get_byte = word[7:0];
            1: get_byte = word[15:8];
            2: get_byte = word[23:16];
            3: get_byte = word[31:24];
        endcase
    endfunction
    
    // Compute expected encryption output for a column
    function automatic logic [31:0] compute_enc_expected(input logic [31:0] input_word);
        logic [7:0] col [4];
        logic [7:0] enc [4];
        begin
            // Extract input bytes
            for (int i = 0; i < 4; i++) begin
                col[i] = get_byte(input_word, i);
            end
            
            // AES MixColumns encryption formula:
            // enc[0] = 2*col[0] ^ 3*col[1] ^ col[2] ^ col[3]
            // enc[1] = col[0] ^ 2*col[1] ^ 3*col[2] ^ col[3]
            // enc[2] = col[0] ^ col[1] ^ 2*col[2] ^ 3*col[3]
            // enc[3] = 3*col[0] ^ col[1] ^ col[2] ^ 2*col[3]
            enc[0] = aes_mult_02(col[0]) ^ aes_mult_03(col[1]) ^ col[2] ^ col[3];
            enc[1] = col[0] ^ aes_mult_02(col[1]) ^ aes_mult_03(col[2]) ^ col[3];
            enc[2] = col[0] ^ col[1] ^ aes_mult_02(col[2]) ^ aes_mult_03(col[3]);
            enc[3] = aes_mult_03(col[0]) ^ col[1] ^ col[2] ^ aes_mult_02(col[3]);
            
            compute_enc_expected = {enc[3], enc[2], enc[1], enc[0]};
        end
    endfunction
    
    // Verify encryption output for a given input
    task automatic check_enc(input logic [31:0] test_input, input string scenario);
        logic [31:0] expected_enc;
        begin
            // Drive input
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Compute expected encryption output
            expected_enc = compute_enc_expected(test_input);
            
            // Compare with actual output
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: mix_out_enc mismatch. Expected 0x%08h, got 0x%08h (input=0x%08h)", 
                       scenario, expected_enc, mix_out_enc, test_input);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Test 1: sum_p0_nonzero - col[1]^col[2]^col[3] != 0
        // Input: col[0]=0x03, col[1]=0x02, col[2]=0x01, col[3]=0x00
        // sum_p[0] = 0x02 ^ 0x01 ^ 0x00 = 0x03 (nonzero)
        check_enc(32'h00_01_02_03, "sum_p0_nonzero");
        
        // Test 2: sum_p0_zero - col[1]^col[2]^col[3] = 0
        // Input: col[0]=0x00, col[1]=0x01, col[2]=0x01, col[3]=0x00
        // sum_p[0] = 0x01 ^ 0x01 ^ 0x00 = 0x00 (zero)
        check_enc(32'h00_01_01_00, "sum_p0_zero");
        
        // Test 3: sum_p3_nonzero - col[0]^col[1]^col[2] != 0
        // Input: col[0]=0x04, col[1]=0x03, col[2]=0x02, col[3]=0x01
        // sum_p[3] = 0x04 ^ 0x03 ^ 0x02 = 0x05 (nonzero)
        check_enc(32'h01_02_03_04, "sum_p3_nonzero");
        
        // Test 4: sum_p3_zero - col[0]^col[1]^col[2] = 0
        // Input: col[0]=0x01, col[1]=0x01, col[2]=0x00, col[3]=0x00
        // sum_p[3] = 0x01 ^ 0x01 ^ 0x00 = 0x00 (zero)
        check_enc(32'h00_01_01_00, "sum_p3_zero");
        
        // Additional edge cases
        // All zeros
        check_enc(32'h00_00_00_00, "all_zero");
        
        // All ones
        check_enc(32'hFF_FF_FF_FF, "all_ones");
        
        // Random patterns
        check_enc(32'hA5_5A_3C_C3, "random1");
        check_enc(32'h0F_F0_FF_00, "random2");
        check_enc(32'h12_34_56_78, "random3");
        check_enc(32'hDE_AD_BE_EF, "random4");
        
        // Boundary values
        check_enc(32'h80_00_00_00, "boundary_80");
        check_enc(32'h00_80_00_00, "boundary_80_2");
        check_enc(32'h00_00_80_00, "boundary_80_3");
        check_enc(32'h00_00_00_80, "boundary_80_4");
        
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
