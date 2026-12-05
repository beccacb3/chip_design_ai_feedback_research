`timescale 1ns/1ps

module tb_REQ_DEC_Y0_Y1;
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
    
    // Helper function to extract byte
    function automatic logic [7:0] get_byte(input logic [31:0] word, input int index);
        case (index)
            0: get_byte = word[7:0];
            1: get_byte = word[15:8];
            2: get_byte = word[23:16];
            3: get_byte = word[31:24];
            default: get_byte = 8'h00;
        endcase
    endfunction
    
    // Helper function to compute aes_mult_04 (multiplication by 4 in GF(2^8))
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] temp;
        logic [7:0] result;
        begin
            // Multiply by 2 first
            temp = (a << 1) ^ (a[7] ? 8'h1b : 8'h00);
            // Multiply by 2 again (total = 4)
            result = (temp << 1) ^ (temp[7] ? 8'h1b : 8'h00);
            aes_mult_04 = result;
        end
    endfunction
    
    // Task to check y0 and y1 values
    task automatic check_y0_y1(input logic [31:0] test_input, input string scenario);
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] expected_y0, expected_y1;
        logic [7:0] actual_y0, actual_y1;
        
        begin
            // Extract columns
            col0 = get_byte(test_input, 0);
            col1 = get_byte(test_input, 1);
            col2 = get_byte(test_input, 2);
            col3 = get_byte(test_input, 3);
            
            // Compute expected y0 and y1
            expected_y0 = aes_mult_04(col2 ^ col0);
            expected_y1 = aes_mult_04(col3 ^ col1);
            
            // Extract actual y0 and y1 from mix_out_dec
            // y0 = mix_out_dec[15:8] (byte 1)
            // y1 = mix_out_dec[23:16] (byte 2)
            actual_y0 = get_byte(mix_out_dec, 1);
            actual_y1 = get_byte(mix_out_dec, 2);
            
            // Check y0
            if (actual_y0 !== expected_y0) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] %s: y0 mismatch. Expected 0x%02h, got 0x%02h", 
                       scenario, expected_y0, actual_y0);
            end
            
            // Check y1
            if (actual_y1 !== expected_y1) begin
                $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] %s: y1 mismatch. Expected 0x%02h, got 0x%02h", 
                       scenario, expected_y1, actual_y1);
            end
            
            $display("INFO: [REQ_DEC_Y0_Y1] %s: y0=0x%02h, y1=0x%02h (expected y0=0x%02h, y1=0x%02h)", 
                     scenario, actual_y0, actual_y1, expected_y0, expected_y1);
        end
    endtask
    
    // Test procedure
    initial begin
        // Test 1: y0_input_nonzero (col2 ^ col0 != 0, col3 ^ col1 == 0)
        mix_in = 32'h00000001; // col0=0x01, col1=0x00, col2=0x00, col3=0x00
        #10;
        check_y0_y1(mix_in, "y0_input_nonzero");
        
        // Test 2: y1_input_nonzero (col3 ^ col1 != 0, col2 ^ col0 == 0)
        mix_in = 32'h00010000; // col0=0x00, col1=0x00, col2=0x00, col3=0x01
        #10;
        check_y0_y1(mix_in, "y1_input_nonzero");
        
        // Test 3: both_inputs_nonzero (both col2 ^ col0 != 0 and col3 ^ col1 != 0)
        mix_in = 32'h01010001; // col0=0x01, col1=0x01, col2=0x01, col3=0x01
        #10;
        check_y0_y1(mix_in, "both_inputs_nonzero");
        
        // Additional edge cases
        // Test 4: All zeros (both inputs zero)
        mix_in = 32'h00000000;
        #10;
        check_y0_y1(mix_in, "all_zero");
        
        // Test 5: Maximum values
        mix_in = 32'hFFFFFFFF;
        #10;
        check_y0_y1(mix_in, "all_ones");
        
        // Test 6: Random pattern
        mix_in = 32'hA5C3E1F0;
        #10;
        check_y0_y1(mix_in, "random_pattern");
        
        $display("PASS: [REQ_DEC_Y0_Y1]");
        $finish;
    end
    
endmodule
