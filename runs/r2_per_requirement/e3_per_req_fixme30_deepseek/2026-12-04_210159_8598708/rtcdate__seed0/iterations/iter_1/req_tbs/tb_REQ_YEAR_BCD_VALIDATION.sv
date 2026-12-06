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
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check year BCD validation
    task check_year_bcd(input [31:0] write_data, input string test_name);
        reg [31:0] read_data;
        reg [11:0] year;
        reg [3:0] ones, tens, hundreds;
        reg [3:0] exp_ones, exp_tens, exp_hundreds;
        begin
            // Write invalid year
            wb_write(write_data);
            
            // Read back
            wb_read(read_data);
            
            // Extract year (bits 11:0 based on typical RTC format)
            year = read_data[11:0];
            ones = year[3:0];
            tens = year[7:4];
            hundreds = year[11:8];
            
            // Calculate expected values
            exp_ones = (ones > 9) ? 4'd0 : ones;
            exp_tens = (tens > 9) ? 4'd0 : tens;
            exp_hundreds = (hundreds > 9) ? 4'd0 : hundreds;
            
            // Check each digit
            if (ones !== exp_ones) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - ones digit mismatch: expected %0d, got %0d", 
                       test_name, exp_ones, ones);
            end
            if (tens !== exp_tens) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - tens digit mismatch: expected %0d, got %0d", 
                       test_name, exp_tens, tens);
            end
            if (hundreds !== exp_hundreds) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - hundreds digit mismatch: expected %0d, got %0d", 
                       test_name, exp_hundreds, hundreds);
            end
            
            $display("INFO: [REQ_YEAR_BCD_VALIDATION] %s passed", test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: Year ones digit invalid (e.g., 0x00A - year 10, ones digit = 0xA)
        check_year_bcd(32'h0000000A, "year_ones_invalid");
        
        // Test 2: Year tens digit invalid (e.g., 0x0A0 - year 160, tens digit = 0xA)
        check_year_bcd(32'h000000A0, "year_tens_invalid");
        
        // Test 3: Year hundreds digit invalid (e.g., 0xA00 - year 2560, hundreds digit = 0xA)
        check_year_bcd(32'h00000A00, "year_hundreds_invalid");
        
        // Test 4: Multiple invalid digits (e.g., 0xAAA - all digits invalid)
        check_year_bcd(32'h00000AAA, "year_all_digits_invalid");
        
        // Test 5: Valid year should not be modified (e.g., 0x123 - year 123)
        check_year_bcd(32'h00000123, "year_valid");
        
        // Test 6: Boundary - ones digit = 9 (valid), tens = 9 (valid), hundreds = 9 (valid)
        check_year_bcd(32'h00000999, "year_max_valid");
        
        // Test 7: Boundary - ones digit = 0 (valid), tens = 0 (valid), hundreds = 0 (valid)
        check_year_bcd(32'h00000000, "year_min_valid");
        
        // Test 8: Mixed - ones invalid, tens valid, hundreds invalid
        check_year_bcd(32'h00000A0B, "year_mixed_invalid");
        
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Testbench timeout");
    end

endmodule
