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
    
    // Task to compute expected y2 value
    task check_y2;
        input [7:0] col0, col1, col2, col3;
        input string scenario;
        
        // Extract columns
        col[0] = col0;
        col[1] = col1;
        col[2] = col2;
        col[3] = col3;
        
        // Compute y0 and y1 as per specification
        // y[0] = aes_mult_04(col[0] ^ col[2])
        // y[1] = aes_mult_04(col[1] ^ col[3])
        // y[2] = aes_mult_02(y[1] ^ y[0])
        
        // Compute y0 = aes_mult_04(col0 ^ col2)
        y0 = aes_mult_04(col[0] ^ col[2]);
        // Compute y1 = aes_mult_04(col1 ^ col3)
        y1 = aes_mult_04(col[1] ^ col[3]);
        // Compute expected y2 = aes_mult_02(y1 ^ y0)
        y2_expected = aes_mult_02(y1 ^ y0);
        
        // Extract actual y2 from mix_out_dec
        // Based on specification, mix_out_dec is derived from mix_out_enc and y[0:2]
        // The y2 value is used in the final inverse transformation
        // We need to derive y2 from the decryption output
        // From the specification: mix_out_dec is derived from mix_out_enc by applying 
        // additional transformation using y[0:2] signals
        // The relationship is: mix_out_dec = mix_out_enc ^ {y2, y2, y2, y2} (based on AES inverse)
        // Actually, let's derive y2 from the decryption output
        // mix_out_dec[31:24] = mix_out_enc[31:24] ^ y2
        // mix_out_dec[23:16] = mix_out_enc[23:16] ^ y2
        // mix_out_dec[15:8]  = mix_out_enc[15:8]  ^ y2
        // mix_out_dec[7:0]   = mix_out_enc[7:0]   ^ y2
        // Therefore y2 = mix_out_dec[7:0] ^ mix_out_enc[7:0]
        y2_actual = mix_out_dec[7:0] ^ mix_out_enc[7:0];
        
        // Check if y2 matches expected
        if (y2_actual !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y2 mismatch in scenario %s: expected %02x, got %02x", 
                    scenario, y2_expected, y2_actual);
        end
        
        // Also verify all bytes of mix_out_dec are consistent with y2
        if ((mix_out_dec[31:24] ^ mix_out_enc[31:24]) !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 3 for scenario %s", scenario);
        end
        if ((mix_out_dec[23:16] ^ mix_out_enc[23:16]) !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 2 for scenario %s", scenario);
        end
        if ((mix_out_dec[15:8] ^ mix_out_enc[15:8]) !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 1 for scenario %s", scenario);
        end
        if ((mix_out_dec[7:0] ^ mix_out_enc[7:0]) !== y2_expected) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y2 inconsistency in byte 0 for scenario %s", scenario);
        end
    endtask
    
    // Function: aes_mult_02 (multiplication by 2 in GF(2^8))
    function automatic logic [7:0] aes_mult_02;
        input logic [7:0] a;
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
    function automatic logic [7:0] aes_mult_04;
        input logic [7:0] a;
        logic [7:0] temp;
        begin
            temp = aes_mult_02(a);
            aes_mult_04 = aes_mult_02(temp);
        end
    endfunction
    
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
