`timescale 1ns/1ps

module tb_REQ_GF_MULT_04;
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
    
    // Function to compute aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic [7:0] aes_mult_02_ref(input [7:0] a);
        logic [7:0] result;
        begin
            result = {a[6:0], 1'b0};
            if (a[7]) result = result ^ 8'h1b;
            return result;
        end
    endfunction
    
    // Function to compute aes_mult_03 (multiplication by 3 in GF(2^8))
    function automatic [7:0] aes_mult_03_ref(input [7:0] a);
        begin
            return aes_mult_02_ref(a) ^ a;
        end
    endfunction
    
    // Function to compute aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic [7:0] aes_mult_04_ref(input [7:0] a);
        logic [7:0] y0;
        begin
            // Left shift by 2
            y0 = {a[5:0], 2'b00};
            // Conditional XOR with 0x1b based on bit 6
            if (a[6]) y0 = y0 ^ 8'h1b;
            // Conditional XOR with 0x36 based on bit 7
            if (a[7]) y0 = y0 ^ 8'h36;
            return y0;
        end
    endfunction
    
    // Function to compute expected mix_out_enc (AES MixColumns encryption)
    function automatic [31:0] expected_enc(input [31:0] in);
        logic [7:0] col [4];
        logic [7:0] out [4];
        begin
            // Extract bytes
            for (int i = 0; i < 4; i++) begin
                col[i] = in[i*8 +: 8];
            end
            
            // AES MixColumns encryption matrix:
            // [2 3 1 1]
            // [1 2 3 1]
            // [1 1 2 3]
            // [3 1 1 2]
            out[0] = aes_mult_02_ref(col[0]) ^ aes_mult_03_ref(col[1]) ^ col[2] ^ col[3];
            out[1] = col[0] ^ aes_mult_02_ref(col[1]) ^ aes_mult_03_ref(col[2]) ^ col[3];
            out[2] = col[0] ^ col[1] ^ aes_mult_02_ref(col[2]) ^ aes_mult_03_ref(col[3]);
            out[3] = aes_mult_03_ref(col[0]) ^ col[1] ^ col[2] ^ aes_mult_02_ref(col[3]);
            
            return {out[3], out[2], out[1], out[0]};
        end
    endfunction
    
    // Function to compute expected mix_out_dec (AES InvMixColumns decryption)
    function automatic [31:0] expected_dec(input [31:0] in);
        logic [7:0] col [4];
        logic [7:0] y [3];
        logic [7:0] out [4];
        begin
            // Extract bytes
            for (int i = 0; i < 4; i++) begin
                col[i] = in[i*8 +: 8];
            end
            
            // Compute y values
            y[0] = aes_mult_04_ref(col[0] ^ col[2]);
            y[1] = aes_mult_04_ref(col[1] ^ col[3]);
            y[2] = aes_mult_02_ref(y[0] ^ y[1]);
            
            // Compute output bytes
            out[0] = y[0] ^ y[2] ^ col[0];
            out[1] = y[1] ^ y[2] ^ col[1];
            out[2] = y[0] ^ y[2] ^ col[2];
            out[3] = y[1] ^ y[2] ^ col[3];
            
            return {out[3], out[2], out[1], out[0]};
        end
    endfunction
    
    // Test task for specific byte patterns
    task automatic test_byte_pattern(input [7:0] byte_val, input string scenario);
        logic [31:0] test_input;
        logic [31:0] exp_enc, exp_dec;
        begin
            // Create test input with the byte in all positions
            test_input = {byte_val, byte_val, byte_val, byte_val};
            mix_in = test_input;
            #1; // Allow combinational logic to settle
            
            // Compute expected values
            exp_enc = expected_enc(test_input);
            exp_dec = expected_dec(test_input);
            
            // Check encryption output
            if (mix_out_enc !== exp_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: mix_out_enc mismatch. Expected %h, got %h", 
                       scenario, exp_enc, mix_out_enc);
            end
            
            // Check decryption output
            if (mix_out_dec !== exp_dec) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: mix_out_dec mismatch. Expected %h, got %h", 
                       scenario, exp_dec, mix_out_dec);
            end
        end
    endtask
    
    // Test all scenarios for aes_mult_04
    initial begin
        // Test y0_upper_bits_00: bits 6,7 = 00
        test_byte_pattern(8'h00, "y0_upper_bits_00");
        test_byte_pattern(8'h01, "y0_upper_bits_00");
        test_byte_pattern(8'h0F, "y0_upper_bits_00");
        test_byte_pattern(8'h3F, "y0_upper_bits_00");
        
        // Test y0_upper_bits_01: bit 6 = 0, bit 7 = 1
        test_byte_pattern(8'h80, "y0_upper_bits_01");
        test_byte_pattern(8'h81, "y0_upper_bits_01");
        test_byte_pattern(8'h8F, "y0_upper_bits_01");
        test_byte_pattern(8'hBF, "y0_upper_bits_01");
        
        // Test y0_upper_bits_10: bit 6 = 1, bit 7 = 0
        test_byte_pattern(8'h40, "y0_upper_bits_10");
        test_byte_pattern(8'h41, "y0_upper_bits_10");
        test_byte_pattern(8'h4F, "y0_upper_bits_10");
        test_byte_pattern(8'h7F, "y0_upper_bits_10");
        
        // Test y0_upper_bits_11: bits 6,7 = 11
        test_byte_pattern(8'hC0, "y0_upper_bits_11");
        test_byte_pattern(8'hC1, "y0_upper_bits_11");
        test_byte_pattern(8'hCF, "y0_upper_bits_11");
        test_byte_pattern(8'hFF, "y0_upper_bits_11");
        
        // Test y1_upper_bits_00: bits 6,7 = 00 (same as y0 for these)
        test_byte_pattern(8'h10, "y1_upper_bits_00");
        test_byte_pattern(8'h20, "y1_upper_bits_00");
        test_byte_pattern(8'h30, "y1_upper_bits_00");
        
        // Test y1_upper_bits_01: bit 6 = 0, bit 7 = 1
        test_byte_pattern(8'h90, "y1_upper_bits_01");
        test_byte_pattern(8'hA0, "y1_upper_bits_01");
        test_byte_pattern(8'hB0, "y1_upper_bits_01");
        
        // Test y1_upper_bits_10: bit 6 = 1, bit 7 = 0
        test_byte_pattern(8'h50, "y1_upper_bits_10");
        test_byte_pattern(8'h60, "y1_upper_bits_10");
        test_byte_pattern(8'h70, "y1_upper_bits_10");
        
        // Test y1_upper_bits_11: bits 6,7 = 11
        test_byte_pattern(8'hD0, "y1_upper_bits_11");
        test_byte_pattern(8'hE0, "y1_upper_bits_11");
        test_byte_pattern(8'hF0, "y1_upper_bits_11");
        
        // Additional edge cases
        test_byte_pattern(8'h02, "y0_upper_bits_00");
        test_byte_pattern(8'h04, "y0_upper_bits_00");
        test_byte_pattern(8'h08, "y0_upper_bits_00");
        test_byte_pattern(8'h10, "y0_upper_bits_00");
        
        // Test with different byte values in different positions
        mix_in = 32'hA5_5A_3C_C3;
        #1;
        if (mix_out_enc !== expected_enc(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mixed pattern: mix_out_enc mismatch");
        end
        if (mix_out_dec !== expected_dec(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] mixed pattern: mix_out_dec mismatch");
        end
        
        mix_in = 32'hFF_00_FF_00;
        #1;
        if (mix_out_enc !== expected_enc(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] alternating pattern: mix_out_enc mismatch");
        end
        if (mix_out_dec !== expected_dec(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] alternating pattern: mix_out_dec mismatch");
        end
        
        mix_in = 32'h12_34_56_78;
        #1;
        if (mix_out_enc !== expected_enc(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] sequential pattern: mix_out_enc mismatch");
        end
        if (mix_out_dec !== expected_dec(mix_in)) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] sequential pattern: mix_out_dec mismatch");
        end
        
        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
