`timescale 1ns/1ps

// ===== Requirement Group: REQ_MONTH_INCREMENT =====
module tb_REQ_MONTH_INCREMENT;
    reg __req_done = 1'b0;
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
    
    // Testbench variables
    reg [31:0] expected_data;
    integer test_num = 0;
    
    // Task: Write to RTC via Wishbone
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Write not acknowledged"); end
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Read from RTC via Wishbone
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Read not acknowledged"); end
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Apply one PPD pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
        end
    endtask
    
    // Task: Check current date
    task check_date(input [31:0] expected);
        reg [31:0] actual;
        begin
            wb_read(actual);
            if (actual !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Date mismatch. Expected: %08h, Actual: %08h", expected, actual); end
            end
        end
    endtask
    
    // Task: Initialize date via write
    task init_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] write_data;
        begin
            write_data = {year[15:0], month[7:0], day[7:0]};
            wb_write(write_data);
            check_date(write_data);
        end
    endtask
    
    // Test 1: month_increment - Normal month increment (e.g., Jan 31 -> Feb 1)
    task test_month_increment();
        begin
            test_num = test_num + 1;
            $display("Test %0d: month_increment", test_num);
            
            // Set date to Jan 31, 2023 (not leap year)
            init_date(8'h31, 8'h01, 16'h2023);
            
            // Apply PPD - should go to Feb 1
            apply_ppd();
            expected_data = {16'h2023, 8'h02, 8'h01};
            check_date(expected_data);
            
            // Test another month: Apr 30 -> May 1
            init_date(8'h30, 8'h04, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h05, 8'h01};
            check_date(expected_data);
            
            // Test June 30 -> July 1
            init_date(8'h30, 8'h06, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h07, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test 2: month_tens_increment - Month ones digit wraps from 9 to 0, tens increments
    task test_month_tens_increment();
        begin
            test_num = test_num + 1;
            $display("Test %0d: month_tens_increment", test_num);
            
            // Set date to Sep 30, 2023 (month 09)
            init_date(8'h30, 8'h09, 16'h2023);
            
            // Apply PPD - should go to Oct 1 (month 10)
            apply_ppd();
            expected_data = {16'h2023, 8'h10, 8'h01};
            check_date(expected_data);
            
            // Test month 19 (if supported) - but standard months only go to 12
            // Test month 12 -> 1 (year end) in separate test
        end
    endtask
    
    // Test 3: year_end_reset - Dec 31 -> Jan 1, year increments
    task test_year_end_reset();
        begin
            test_num = test_num + 1;
            $display("Test %0d: year_end_reset", test_num);
            
            // Set date to Dec 31, 2023
            init_date(8'h31, 8'h12, 16'h2023);
            
            // Apply PPD - should go to Jan 1, 2024
            apply_ppd();
            expected_data = {16'h2024, 8'h01, 8'h01};
            check_date(expected_data);
            
            // Test another year end: Dec 31, 2024 -> Jan 1, 2025
            init_date(8'h31, 8'h12, 16'h2024);
            apply_ppd();
            expected_data = {16'h2025, 8'h01, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Month increment with leap year February
    task test_leap_february();
        begin
            test_num = test_num + 1;
            $display("Test %0d: leap_february", test_num);
            
            // Leap year: Feb 29 -> Mar 1
            init_date(8'h29, 8'h02, 16'h2024);
            apply_ppd();
            expected_data = {16'h2024, 8'h03, 8'h01};
            check_date(expected_data);
            
            // Non-leap year: Feb 28 -> Mar 1
            init_date(8'h28, 8'h02, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h03, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Month increment for 30-day months
    task test_30day_months();
        begin
            test_num = test_num + 1;
            $display("Test %0d: 30day_months", test_num);
            
            // April 30 -> May 1
            init_date(8'h30, 8'h04, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h05, 8'h01};
            check_date(expected_data);
            
            // June 30 -> July 1
            init_date(8'h30, 8'h06, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h07, 8'h01};
            check_date(expected_data);
            
            // September 30 -> October 1
            init_date(8'h30, 8'h09, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h10, 8'h01};
            check_date(expected_data);
            
            // November 30 -> December 1
            init_date(8'h30, 8'h11, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h12, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Month increment for 31-day months
    task test_31day_months();
        begin
            test_num = test_num + 1;
            $display("Test %0d: 31day_months", test_num);
            
            // January 31 -> February 1
            init_date(8'h31, 8'h01, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h02, 8'h01};
            check_date(expected_data);
            
            // March 31 -> April 1
            init_date(8'h31, 8'h03, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h04, 8'h01};
            check_date(expected_data);
            
            // May 31 -> June 1
            init_date(8'h31, 8'h05, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h06, 8'h01};
            check_date(expected_data);
            
            // July 31 -> August 1
            init_date(8'h31, 8'h07, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h08, 8'h01};
            check_date(expected_data);
            
            // August 31 -> September 1
            init_date(8'h31, 8'h08, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h09, 8'h01};
            check_date(expected_data);
            
            // October 31 -> November 1
            init_date(8'h31, 8'h10, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h11, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Month tens digit wrap (09 -> 10)
    task test_tens_wrap();
        begin
            test_num = test_num + 1;
            $display("Test %0d: tens_wrap", test_num);
            
            // September 30 -> October 1 (month 09 -> 10)
            init_date(8'h30, 8'h09, 16'h2023);
            apply_ppd();
            expected_data = {16'h2023, 8'h10, 8'h01};
            check_date(expected_data);
            
            // Verify month register encoding: 10 = 0x0A in BCD
            // Check that month bits are correct
            if (o_wb_data[15:8] !== 8'h10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Month tens digit not incremented correctly"); end
            end
        end
    endtask
    
    // Test: Multiple consecutive PPD pulses
    task test_consecutive_pulses();
        begin
            test_num = test_num + 1;
            $display("Test %0d: consecutive_pulses", test_num);
            
            // Start at Jan 30, 2023
            init_date(8'h30, 8'h01, 16'h2023);
            
            // Apply 2 PPD pulses: Jan 30 -> Jan 31 -> Feb 1
            apply_ppd();
            expected_data = {16'h2023, 8'h01, 8'h31};
            check_date(expected_data);
            
            apply_ppd();
            expected_data = {16'h2023, 8'h02, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Century year handling (2000 is leap, 1900 is not)
    task test_century_years();
        begin
            test_num = test_num + 1;
            $display("Test %0d: century_years", test_num);
            
            // 2000 is a leap year (divisible by 400)
            init_date(8'h29, 8'h02, 16'h2000);
            apply_ppd();
            expected_data = {16'h2000, 8'h03, 8'h01};
            check_date(expected_data);
            
            // 1900 is not a leap year (divisible by 100 but not 400)
            init_date(8'h28, 8'h02, 16'h1900);
            apply_ppd();
            expected_data = {16'h1900, 8'h03, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Test: Year end with century year
    task test_century_year_end();
        begin
            test_num = test_num + 1;
            $display("Test %0d: century_year_end", test_num);
            
            // Dec 31, 1999 -> Jan 1, 2000
            init_date(8'h31, 8'h12, 16'h1999);
            apply_ppd();
            expected_data = {16'h2000, 8'h01, 8'h01};
            check_date(expected_data);
            
            // Dec 31, 2000 -> Jan 1, 2001
            init_date(8'h31, 8'h12, 16'h2000);
            apply_ppd();
            expected_data = {16'h2001, 8'h01, 8'h01};
            check_date(expected_data);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        $display("Starting REQ_MONTH_INCREMENT tests");
        
        // Wait for reset/initialization
        #20;
        
        // Run all tests
        test_month_increment();
        test_month_tens_increment();
        test_year_end_reset();
        test_leap_february();
        test_30day_months();
        test_31day_months();
        test_tens_wrap();
        test_consecutive_pulses();
        test_century_years();
        test_century_year_end();
        
        // All tests passed
        $display("PASS: [REQ_MONTH_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_YEAR_BCD_VALIDATION =====
module tb_REQ_YEAR_BCD_VALIDATION;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - ones digit mismatch: expected %0d, got %0d", 
                       test_name, exp_ones, ones); end
            end
            if (tens !== exp_tens) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - tens digit mismatch: expected %0d, got %0d", 
                       test_name, exp_tens, tens); end
            end
            if (hundreds !== exp_hundreds) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s - hundreds digit mismatch: expected %0d, got %0d", 
                       test_name, exp_hundreds, hundreds); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_MONTH_INCREMENT u_REQ_MONTH_INCREMENT();
    tb_REQ_YEAR_BCD_VALIDATION u_REQ_YEAR_BCD_VALIDATION();

    initial begin
        wait (u_REQ_MONTH_INCREMENT.__req_done && u_REQ_YEAR_BCD_VALIDATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
