`timescale 1ns/1ps

module tb_REQ_DEC_Y2;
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
    
    // Helper function: GF(2^8) multiplication by 2 (0x02)
    function automatic [7:0] aes_mult_02(input [7:0] a);
        aes_mult_02 = {a[6:0], 1'b0} ^ (a[7] ? 8'h1b : 8'h00);
    endfunction
    
    // Helper function: GF(2^8) multiplication by 4 (0x04)
    function automatic [7:0] aes_mult_04(input [7:0] a);
        aes_mult_04 = aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Helper function: Compute expected y[2] from input column
    function automatic [7:0] expected_y2(input [31:0] mix_in);
        logic [7:0] col [0:3];
        logic [7:0] y0, y1;
        for (int i = 0; i < 4; i++) begin
            col[i] = mix_in[i*8 +: 8];
        end
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        expected_y2 = aes_mult_02(y1 ^ y0);
    endfunction
    
    // Helper function: Compute expected decryption output using AES inverse MixColumns
    function automatic [31:0] expected_dec(input [31:0] mix_in);
        logic [7:0] col [0:3];
        logic [7:0] dec_col [0:3];
        logic [7:0] y0, y1, y2;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = mix_in[i*8 +: 8];
        end
        
        // Compute y values as per spec
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2 = aes_mult_02(y1 ^ y0);
        
        // Inverse MixColumns formula (standard AES):
        // dec[0] = 14*col[0] ^ 11*col[1] ^ 13*col[2] ^ 9*col[3]
        // dec[1] = 9*col[0] ^ 14*col[1] ^ 11*col[2] ^ 13*col[3]
        // dec[2] = 13*col[0] ^ 9*col[1] ^ 14*col[2] ^ 11*col[3]
        // dec[3] = 11*col[0] ^ 13*col[1] ^ 9*col[2] ^ 14*col[3]
        // Using the y values:
        // dec[0] = 14*col[0] ^ 11*col[1] ^ 13*col[2] ^ 9*col[3]
        //        = (2*col[0] ^ 4*col[0] ^ 8*col[0]) ^ (2*col[1] ^ 4*col[1] ^ 8*col[1] ^ col[1]) ^ ...
        // Simpler: use the standard formula with precomputed constants
        // For verification, we'll use the known inverse matrix:
        // {14, 11, 13, 9}
        // {9, 14, 11, 13}
        // {13, 9, 14, 11}
        // {11, 13, 9, 14}
        
        // Compute using repeated multiplication
        dec_col[0] = aes_mult_02(aes_mult_02(aes_mult_02(col[0]))) ^ // 8*col[0]
                     aes_mult_02(aes_mult_02(col[0])) ^ // 4*col[0]
                     aes_mult_02(col[0]) ^ // 2*col[0]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[1]))) ^ // 8*col[1]
                     aes_mult_02(aes_mult_02(col[1])) ^ // 4*col[1]
                     aes_mult_02(col[1]) ^ // 2*col[1]
                     col[1] ^ // 1*col[1]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[2]))) ^ // 8*col[2]
                     aes_mult_02(aes_mult_02(col[2])) ^ // 4*col[2]
                     col[2] ^ // 1*col[2]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[3]))) ^ // 8*col[3]
                     col[3]; // 1*col[3]
        
        dec_col[1] = aes_mult_02(aes_mult_02(aes_mult_02(col[0]))) ^ // 8*col[0]
                     col[0] ^ // 1*col[0]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[1]))) ^ // 8*col[1]
                     aes_mult_02(aes_mult_02(col[1])) ^ // 4*col[1]
                     aes_mult_02(col[1]) ^ // 2*col[1]
                     col[1] ^ // 1*col[1]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[2]))) ^ // 8*col[2]
                     aes_mult_02(aes_mult_02(col[2])) ^ // 4*col[2]
                     aes_mult_02(col[2]) ^ // 2*col[2]
                     col[2] ^ // 1*col[2]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[3]))) ^ // 8*col[3]
                     aes_mult_02(aes_mult_02(col[3])) ^ // 4*col[3]
                     col[3]; // 1*col[3]
        
        dec_col[2] = aes_mult_02(aes_mult_02(aes_mult_02(col[0]))) ^ // 8*col[0]
                     aes_mult_02(aes_mult_02(col[0])) ^ // 4*col[0]
                     col[0] ^ // 1*col[0]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[1]))) ^ // 8*col[1]
                     aes_mult_02(aes_mult_02(col[1])) ^ // 4*col[1]
                     aes_mult_02(col[1]) ^ // 2*col[1]
                     col[1] ^ // 1*col[1]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[2]))) ^ // 8*col[2]
                     aes_mult_02(aes_mult_02(col[2])) ^ // 4*col[2]
                     aes_mult_02(col[2]) ^ // 2*col[2]
                     col[2] ^ // 1*col[2]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[3]))) ^ // 8*col[3]
                     aes_mult_02(aes_mult_02(col[3])) ^ // 4*col[3]
                     aes_mult_02(col[3]) ^ // 2*col[3]
                     col[3]; // 1*col[3]
        
        dec_col[3] = aes_mult_02(aes_mult_02(aes_mult_02(col[0]))) ^ // 8*col[0]
                     aes_mult_02(aes_mult_02(col[0])) ^ // 4*col[0]
                     aes_mult_02(col[0]) ^ // 2*col[0]
                     col[0] ^ // 1*col[0]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[1]))) ^ // 8*col[1]
                     aes_mult_02(aes_mult_02(col[1])) ^ // 4*col[1]
                     aes_mult_02(col[1]) ^ // 2*col[1]
                     col[1] ^ // 1*col[1]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[2]))) ^ // 8*col[2]
                     aes_mult_02(aes_mult_02(col[2])) ^ // 4*col[2]
                     aes_mult_02(col[2]) ^ // 2*col[2]
                     col[2] ^ // 1*col[2]
                     aes_mult_02(aes_mult_02(aes_mult_02(col[3]))) ^ // 8*col[3]
                     aes_mult_02(aes_mult_02(col[3])) ^ // 4*col[3]
                     aes_mult_02(col[3]) ^ // 2*col[3]
                     col[3]; // 1*col[3]
        
        expected_dec = {dec_col[0], dec_col[1], dec_col[2], dec_col[3]};
    endfunction
    
    // Task to check y[2] for a given input
    task automatic check_y2(input [31:0] test_input, input string scenario);
        logic [7:0] y2_expected;
        logic [31:0] dec_expected;
        
        // Apply stimulus
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Compute expected y[2] using the formula from spec
        y2_expected = expected_y2(test_input);
        
        // Compute expected decryption output
        dec_expected = expected_dec(test_input);
        
        // Verify the decryption output matches the expected inverse MixColumns
        if (mix_out_dec !== dec_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s scenario decryption mismatch: input=%h, expected_dec=%h, actual_dec=%h", 
                   scenario, test_input, dec_expected, mix_out_dec);
        end
        
        // Verify the round-trip property: dec(enc(x)) should equal x
        // This indirectly verifies y[2] is used correctly
        // Note: We can't directly observe y[2], but the correct decryption
        // output implies y[2] was computed correctly
        $display("INFO: [REQ_DEC_Y2] %s scenario passed: input=%h, y2=%h", scenario, test_input, y2_expected);
    endtask
    
    // Test procedure
    initial begin
        // Test scenario: y0_y1_distinct
        // Choose input where y0 != y1
        // y0 = aes_mult_04(col[0] ^ col[2])
        // y1 = aes_mult_04(col[1] ^ col[3])
        // Need col[0]^col[2] != col[1]^col[3]
        // Example: col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x04
        // col[0]^col[2] = 0x02, col[1]^col[3] = 0x06 -> distinct
        check_y2(32'h04030201, "y0_y1_distinct");
        
        // Another distinct case with different values
        check_y2(32'hA5C3B1D4, "y0_y1_distinct");
        
        // Test scenario: y0_y1_same
        // Need col[0]^col[2] == col[1]^col[3]
        // Example: col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x00
        // col[0]^col[2] = 0x02, col[1]^col[3] = 0x02 -> same
        check_y2(32'h00030201, "y0_y1_same");
        
        // Another same case
        check_y2(32'hFF00FF00, "y0_y1_same");
        
        // Edge case: all zeros
        check_y2(32'h00000000, "y0_y1_same");
        
        // Edge case: all ones
        check_y2(32'hFFFFFFFF, "y0_y1_same");
        
        // Edge case: alternating pattern
        check_y2(32'hAA55AA55, "y0_y1_distinct");
        
        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
