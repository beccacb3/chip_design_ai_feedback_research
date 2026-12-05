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
    
    // Task: Write date via Wishbone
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
    
    // Task: Read date via Wishbone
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
    
    // Task: Check month value
    task check_month(input [4:0] expected, input string scenario);
        reg [31:0] read_data;
        reg [4:0] actual_month;
        begin
            wb_read(read_data);
            actual_month = read_data[12:8]; // month is bits [12:8]
            if (actual_month !== expected) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Expected month %0d, got %0d", 
                       scenario, expected, actual_month);
            end
        end
    endtask
    
    // Task: Check full date
    task check_date(input [4:0] exp_day, input [4:0] exp_mon, input [15:0] exp_year, input string scenario);
        reg [31:0] read_data;
        reg [4:0] actual_day;
        reg [4:0] actual_mon;
        reg [15:0] actual_year;
        begin
            wb_read(read_data);
            actual_day = read_data[4:0];
            actual_mon = read_data[12:8];
            actual_year = read_data[31:16];
            if (actual_day !== exp_day || actual_mon !== exp_mon || actual_year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Expected day=%0d mon=%0d year=%0d, got day=%0d mon=%0d year=%0d",
                       scenario, exp_day, exp_mon, exp_year, actual_day, actual_mon, actual_year);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset
        #20;
        
        // Test 1: month_increment - Normal month increment
        // Set date to Jan 31, 2020
        wb_write(32'h0000_071F); // year=2020, month=01, day=31
        check_date(5'd31, 5'd1, 16'd2020, "initial_setup");
        
        // Apply PPD - should go to Feb 1
        apply_ppd();
        check_date(5'd1, 5'd2, 16'd2020, "month_increment");
        
        // Test 2: month_tens_increment - Month with tens digit increment
        // Set date to Sep 30, 2020 (month=9)
        wb_write(32'h0000_0719); // year=2020, month=09, day=30
        check_date(5'd30, 5'd9, 16'd2020, "tens_setup");
        
        // Apply PPD - should go to Oct 1 (month=10, tens digit increments)
        apply_ppd();
        check_date(5'd1, 5'd10, 16'd2020, "month_tens_increment");
        
        // Test 3: year_end_reset - December 31 to January 1
        // Set date to Dec 31, 2020
        wb_write(32'h0000_0C1F); // year=2020, month=12, day=31
        check_date(5'd31, 5'd12, 16'd2020, "year_end_setup");
        
        // Apply PPD - should go to Jan 1, 2021
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2021, "year_end_reset");
        
        // Additional edge case: Month 9 to 10 with day 30
        // Set date to Sep 30, 2021
        wb_write(32'h0000_091E); // year=2021, month=09, day=30
        check_date(5'd30, 5'd9, 16'd2021, "tens_setup2");
        
        apply_ppd();
        check_date(5'd1, 5'd10, 16'd2021, "month_tens_increment2");
        
        // Test month 10 to 11
        // Set date to Oct 31, 2021
        wb_write(32'h0000_0A1F); // year=2021, month=10, day=31
        check_date(5'd31, 5'd10, 16'd2021, "oct_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd11, 16'd2021, "oct_to_nov");
        
        // Test month 11 to 12
        // Set date to Nov 30, 2021
        wb_write(32'h0000_0B1E); // year=2021, month=11, day=30
        check_date(5'd30, 5'd11, 16'd2021, "nov_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd12, 16'd2021, "nov_to_dec");
        
        // Test month 12 to 1 (year end)
        // Set date to Dec 31, 2021
        wb_write(32'h0000_0C1F); // year=2021, month=12, day=31
        check_date(5'd31, 5'd12, 16'd2021, "dec_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2022, "dec_to_jan");
        
        // Test month 1 to 2
        // Set date to Jan 31, 2022
        wb_write(32'h0000_011F); // year=2022, month=01, day=31
        check_date(5'd31, 5'd1, 16'd2022, "jan_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd2, 16'd2022, "jan_to_feb");
        
        // Test month 2 to 3 (non-leap year)
        // Set date to Feb 28, 2022
        wb_write(32'h0000_021C); // year=2022, month=02, day=28
        check_date(5'd28, 5'd2, 16'd2022, "feb_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd3, 16'd2022, "feb_to_mar");
        
        // Test month 3 to 4
        // Set date to Mar 31, 2022
        wb_write(32'h0000_031F); // year=2022, month=03, day=31
        check_date(5'd31, 5'd3, 16'd2022, "mar_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd4, 16'd2022, "mar_to_apr");
        
        // Test month 4 to 5
        // Set date to Apr 30, 2022
        wb_write(32'h0000_041E); // year=2022, month=04, day=30
        check_date(5'd30, 5'd4, 16'd2022, "apr_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd5, 16'd2022, "apr_to_may");
        
        // Test month 5 to 6
        // Set date to May 31, 2022
        wb_write(32'h0000_051F); // year=2022, month=05, day=31
        check_date(5'd31, 5'd5, 16'd2022, "may_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd6, 16'd2022, "may_to_jun");
        
        // Test month 6 to 7
        // Set date to Jun 30, 2022
        wb_write(32'h0000_061E); // year=2022, month=06, day=30
        check_date(5'd30, 5'd6, 16'd2022, "jun_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd7, 16'd2022, "jun_to_jul");
        
        // Test month 7 to 8
        // Set date to Jul 31, 2022
        wb_write(32'h0000_071F); // year=2022, month=07, day=31
        check_date(5'd31, 5'd7, 16'd2022, "jul_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd8, 16'd2022, "jul_to_aug");
        
        // Test month 8 to 9
        // Set date to Aug 31, 2022
        wb_write(32'h0000_081F); // year=2022, month=08, day=31
        check_date(5'd31, 5'd8, 16'd2022, "aug_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd9, 16'd2022, "aug_to_sep");
        
        // Test month 9 to 10 (tens digit increment)
        // Set date to Sep 30, 2022
        wb_write(32'h0000_091E); // year=2022, month=09, day=30
        check_date(5'd30, 5'd9, 16'd2022, "sep_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd10, 16'd2022, "sep_to_oct");
        
        // Test month 10 to 11
        // Set date to Oct 31, 2022
        wb_write(32'h0000_0A1F); // year=2022, month=10, day=31
        check_date(5'd31, 5'd10, 16'd2022, "oct_setup2");
        
        apply_ppd();
        check_date(5'd1, 5'd11, 16'd2022, "oct_to_nov2");
        
        // Test month 11 to 12
        // Set date to Nov 30, 2022
        wb_write(32'h0000_0B1E); // year=2022, month=11, day=30
        check_date(5'd30, 5'd11, 16'd2022, "nov_setup2");
        
        apply_ppd();
        check_date(5'd1, 5'd12, 16'd2022, "nov_to_dec2");
        
        // Test year end reset
        // Set date to Dec 31, 2022
        wb_write(32'h0000_0C1F); // year=2022, month=12, day=31
        check_date(5'd31, 5'd12, 16'd2022, "dec_setup2");
        
        apply_ppd();
        check_date(5'd1, 5'd1, 16'd2023, "year_end_reset2");
        
        // Test leap year February
        // Set date to Feb 29, 2024 (leap year)
        wb_write(32'h0000_021D); // year=2024, month=02, day=29
        check_date(5'd29, 5'd2, 16'd2024, "leap_feb_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd3, 16'd2024, "leap_feb_to_mar");
        
        // Test non-leap year February
        // Set date to Feb 28, 2023
        wb_write(32'h0000_021C); // year=2023, month=02, day=28
        check_date(5'd28, 5'd2, 16'd2023, "nonleap_feb_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd3, 16'd2023, "nonleap_feb_to_mar");
        
        // Test century year (not leap)
        // Set date to Feb 28, 1900
        wb_write(32'h076C_021C); // year=1900, month=02, day=28
        check_date(5'd28, 5'd2, 16'd1900, "century_feb_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd3, 16'd1900, "century_feb_to_mar");
        
        // Test 400-year century (leap)
        // Set date to Feb 29, 2000
        wb_write(32'h07D0_021D); // year=2000, month=02, day=29
        check_date(5'd29, 5'd2, 16'd2000, "four_century_feb_setup");
        
        apply_ppd();
        check_date(5'd1, 5'd3, 16'd2000, "four_century_feb_to_mar");
        
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

endmodule
