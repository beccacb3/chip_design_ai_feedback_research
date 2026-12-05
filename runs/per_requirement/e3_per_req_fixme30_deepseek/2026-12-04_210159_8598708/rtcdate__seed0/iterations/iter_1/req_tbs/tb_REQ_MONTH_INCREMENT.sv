`timescale 1ns/1ps

module tb_REQ_MONTH_INCREMENT;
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
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Write not acknowledged");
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
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Read not acknowledged");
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
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Date mismatch. Expected: %08h, Actual: %08h", expected, actual);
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
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Month tens digit not incremented correctly");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test timeout");
    end

endmodule
