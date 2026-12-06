`timescale 1ns/1ps

module tb_REQ_YEAR_BCD_VALIDATION;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // DUT instantiation
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Test variables
    reg [31:0] expected_data;
    integer test_num = 0;
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Wishbone write not acknowledged");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Wishbone read not acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check year BCD validation
    task check_year_bcd(input [31:0] write_data, input [3:0] expected_ones, 
                        input [3:0] expected_tens, input [3:0] expected_hundreds, 
                        input string test_name);
        reg [31:0] read_data;
        reg [3:0] ones, tens, hundreds;
        begin
            test_num = test_num + 1;
            wb_write(write_data);
            wb_read(read_data);
            
            // Extract BCD digits from year (bits [11:0] = year, [3:0]=ones, [7:4]=tens, [11:8]=hundreds)
            ones = read_data[3:0];
            tens = read_data[7:4];
            hundreds = read_data[11:8];
            
            if (ones !== expected_ones) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: Year ones digit = %0d, expected %0d", 
                       test_name, ones, expected_ones);
            end
            if (tens !== expected_tens) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: Year tens digit = %0d, expected %0d", 
                       test_name, tens, expected_tens);
            end
            if (hundreds !== expected_hundreds) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: Year hundreds digit = %0d, expected %0d", 
                       test_name, hundreds, expected_hundreds);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        
        // Test 1: year_ones_invalid - ones digit > 9
        // Write year with ones digit = 0xA (10), tens = 0x2, hundreds = 0x0
        // Expected: ones reset to 0, tens and hundreds unchanged
        check_year_bcd(32'h0000_002A, 4'h0, 4'h2, 4'h0, "year_ones_invalid");
        
        // Test 2: year_tens_invalid - tens digit > 9
        // Write year with ones = 0x5, tens = 0xB (11), hundreds = 0x1
        // Expected: tens reset to 0, ones and hundreds unchanged
        check_year_bcd(32'h0000_01B5, 4'h5, 4'h0, 4'h1, "year_tens_invalid");
        
        // Test 3: year_hundreds_invalid - hundreds digit > 9
        // Write year with ones = 0x3, tens = 0x4, hundreds = 0xC (12)
        // Expected: hundreds reset to 0, ones and tens unchanged
        check_year_bcd(32'h0000_0C43, 4'h3, 4'h4, 4'h0, "year_hundreds_invalid");
        
        // Test 4: Multiple invalid digits
        // Write year with ones = 0xD (13), tens = 0xE (14), hundreds = 0xF (15)
        // Expected: all digits reset to 0
        check_year_bcd(32'h0000_0FED, 4'h0, 4'h0, 4'h0, "all_digits_invalid");
        
        // Test 5: Valid BCD digits should not be modified
        // Write year with ones = 0x9, tens = 0x9, hundreds = 0x9
        // Expected: all digits unchanged
        check_year_bcd(32'h0000_0999, 4'h9, 4'h9, 4'h9, "valid_bcd_digits");
        
        // Test 6: Boundary - ones digit = 9 (valid), tens = 9 (valid), hundreds = 9 (valid)
        // Write year with ones = 0x9, tens = 0x9, hundreds = 0x9
        // Expected: all digits unchanged
        check_year_bcd(32'h0000_0999, 4'h9, 4'h9, 4'h9, "boundary_valid");
        
        // Test 7: Boundary - ones digit = 0xA (invalid), tens = 0x0, hundreds = 0x0
        // Expected: ones reset to 0, tens and hundreds unchanged
        check_year_bcd(32'h0000_000A, 4'h0, 4'h0, 4'h0, "ones_boundary_invalid");
        
        // Test 8: Boundary - tens digit = 0xA (invalid), ones = 0x0, hundreds = 0x0
        // Expected: tens reset to 0, ones and hundreds unchanged
        check_year_bcd(32'h0000_00A0, 4'h0, 4'h0, 4'h0, "tens_boundary_invalid");
        
        // Test 9: Boundary - hundreds digit = 0xA (invalid), ones = 0x0, tens = 0x0
        // Expected: hundreds reset to 0, ones and tens unchanged
        check_year_bcd(32'h0000_0A00, 4'h0, 4'h0, 4'h0, "hundreds_boundary_invalid");
        
        // Test 10: Mixed valid/invalid - ones = 0x5 (valid), tens = 0xA (invalid), hundreds = 0x5 (valid)
        // Expected: tens reset to 0, ones and hundreds unchanged
        check_year_bcd(32'h0000_05A5, 4'h5, 4'h0, 4'h5, "mixed_valid_invalid");
        
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Testbench timeout");
    end

endmodule
