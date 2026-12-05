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
    
    // Testbench local signals
    logic [7:0] col [0:3];
    logic [7:0] y0, y1, y2_expected;
    logic [7:0] y2_actual;
    
    // Function: aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        begin
            result = a << 1;
            if (a[7]) begin
                result = result ^ 8'h1b;
            end
            aes_mult_02 = result;
        end
    endfunction
    
    // Function: aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        begin
            temp = aes_mult_02(a);
            aes_mult_04 = aes_mult_02(temp);
        end
    endfunction
    
    // Task to compute expected y2 value and check against DUT
    task check_y2;
        input [7:0] col0, col1, col2, col3;
        input string scenario;
        logic [7:0] y0_tmp, y1_tmp;
        logic [7:0] y2_exp;
        logic [7:0] y2_act;
        logic [7:0] dec_byte0, dec_byte1, dec_byte2, dec_byte3;
        logic [7:0] enc_byte0, enc_byte1, enc_byte2, enc_byte3;
        
        begin
            // Compute y0 = aes_mult_04(col0 ^ col2)
            y0_tmp = aes_mult_04(col0 ^ col2);
            // Compute y1 = aes_mult_04(col1 ^ col3)
            y1_tmp = aes_mult_04(col1 ^ col3);
            // Compute expected y2 = aes_mult_02(y1 ^ y0)
            y2_exp = aes_mult_02(y1_tmp ^ y0_tmp);
            
            // Extract bytes from DUT outputs
            enc_byte0 = mix_out_enc[7:0];
            enc_byte1 = mix_out_enc[15:8];
            enc_byte2 = mix_out_enc[23:16];
            enc_byte3 = mix_out_enc[31:24];
            dec_byte0 = mix_out_dec[7:0];
            dec_byte1 = mix_out_dec[15:8];
            dec_byte2 = mix_out_dec[23:16];
            dec_byte3 = mix_out_dec[31:24];
            
            // Derive y2 from each byte pair (dec = enc ^ y2 for each byte)
            // This is based on the AES inverse MixColumns structure where
            // y2 is XORed with each byte of the encryption output
            y2_act = dec_byte0 ^ enc_byte0;
            
            // Check y2 consistency across all bytes
            if ((dec_byte1 ^ enc_byte1) !== y2_act) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 1 for scenario %s", scenario);
            end
            if ((dec_byte2 ^ enc_byte2) !== y2_act) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 2 for scenario %s", scenario);
            end
            if ((dec_byte3 ^ enc_byte3) !== y2_act) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 3 for scenario %s", scenario);
            end
            
            // Check y2 matches expected value
            if (y2_act !== y2_exp) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] y2 mismatch in scenario %s: expected %02x, got %02x", 
                        scenario, y2_exp, y2_act);
            end
            
            // Also verify the relationship y2 = aes_mult_02(y1 ^ y0) directly
            if (y2_exp !== aes_mult_02(y1_tmp ^ y0_tmp)) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] y2 computation error in scenario %s", scenario);
            end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Test scenario: y0_y1_distinct
        // Choose values where y0 != y1
        mix_in = 32'h12345678;
        #1; // Wait for combinational logic to settle
        check_y2(8'h12, 8'h34, 8'h56, 8'h78, "y0_y1_distinct");
        
        // Another distinct case
        mix_in = 32'hA1B2C3D4;
        #1;
        check_y2(8'hA1, 8'hB2, 8'hC3, 8'hD4, "y0_y1_distinct");
        
        // Test scenario: y0_y1_same
        // Choose values where y0 == y1
        // y0 = aes_mult_04(col0 ^ col2)
        // y1 = aes_mult_04(col1 ^ col3)
        // For y0 == y1, need col0 ^ col2 == col1 ^ col3
        // Example: col0=0x01, col2=0x02, col1=0x03, col3=0x00
        // 0x01^0x02 = 0x03, 0x03^0x00 = 0x03
        mix_in = 32'h01030200;
        #1;
        check_y2(8'h01, 8'h03, 8'h02, 8'h00, "y0_y1_same");
        
        // Another same case
        // col0=0xAA, col2=0x55, col1=0xCC, col3=0x33
        // 0xAA^0x55 = 0xFF, 0xCC^0x33 = 0xFF
        mix_in = 32'hAACC5533;
        #1;
        check_y2(8'hAA, 8'hCC, 8'h55, 8'h33, "y0_y1_same");
        
        // Edge case: all zeros
        mix_in = 32'h00000000;
        #1;
        check_y2(8'h00, 8'h00, 8'h00, 8'h00, "y0_y1_same");
        
        // Edge case: all ones
        mix_in = 32'hFFFFFFFF;
        #1;
        check_y2(8'hFF, 8'hFF, 8'hFF, 8'hFF, "y0_y1_same");
        
        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end
    
endmodule
