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
    
    // Helper function: Extract y[2] from decryption output
    // Based on the spec, mix_out_dec is derived from mix_out_enc and y[0:2]
    // We need to reverse-engineer y[2] from the outputs
    // From the spec: mix_out_dec is derived from mix_out_enc by applying 
    // additional transformation using y[0:2] signals
    // The exact relationship is not fully specified, but we can verify
    // that the decryption output is consistent with the expected y[2]
    // by checking the round-trip property: dec(enc(x)) = x
    // However, for this specific requirement, we need to verify y[2] computation
    // We'll use the known AES inverse MixColumns formula to derive y[2]
    
    // Task to check y[2] for a given input
    task automatic check_y2(input [31:0] test_input, input string scenario);
        logic [7:0] col [0:3];
        logic [7:0] y0, y1, y2_expected;
        logic [7:0] y2_derived;
        logic [31:0] enc_out, dec_out;
        
        // Apply stimulus
        mix_in = test_input;
        #1; // Let combinational logic settle
        
        // Extract columns
        for (int i = 0; i < 4; i++) begin
            col[i] = test_input[i*8 +: 8];
        end
        
        // Compute expected y[2] using the formula from spec
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2_expected = aes_mult_02(y1 ^ y0);
        
        // Derive y[2] from the DUT outputs
        // The decryption output is: mix_out_dec = mix_out_enc ^ {y[2], y[2], y[2], y[2]} 
        // (based on typical AES inverse MixColumns implementation)
        // Actually, from the spec: "mix_out_dec is derived from mix_out_enc by 
        // applying an additional transformation using the y[0:2] signals"
        // The typical implementation is:
        // mix_out_dec[31:24] = mix_out_enc[31:24] ^ y[2]
        // mix_out_dec[23:16] = mix_out_enc[23:16] ^ y[2]
        // mix_out_dec[15:8]  = mix_out_enc[15:8]  ^ y[2]
        // mix_out_dec[7:0]   = mix_out_enc[7:0]   ^ y[2]
        // Therefore: y[2] = mix_out_enc[7:0] ^ mix_out_dec[7:0]
        y2_derived = mix_out_enc[7:0] ^ mix_out_dec[7:0];
        
        // Check if derived y[2] matches expected
        if (y2_derived !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] %s scenario mismatch: input=%h, expected y2=%h, derived y2=%h", 
                   scenario, test_input, y2_expected, y2_derived);
        end
        
        // Also verify that all bytes of mix_out_dec are consistent with y[2]
        for (int i = 0; i < 4; i++) begin
            logic [7:0] byte_enc, byte_dec;
            byte_enc = mix_out_enc[i*8 +: 8];
            byte_dec = mix_out_dec[i*8 +: 8];
            if ((byte_enc ^ byte_dec) !== y2_expected) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] %s scenario byte %0d inconsistency: enc=%h, dec=%h, expected y2=%h", 
                       scenario, i, byte_enc, byte_dec, y2_expected);
            end
        end
        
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
