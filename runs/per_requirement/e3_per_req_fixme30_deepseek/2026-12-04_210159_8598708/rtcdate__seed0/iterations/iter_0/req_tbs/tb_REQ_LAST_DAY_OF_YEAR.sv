`timescale 1ns/1ps

module tb_REQ_LAST_DAY_OF_YEAR;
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
    
    // Task to set date via Wishbone
    task set_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] wb_data;
        begin
            wb_data = {year[15:0], month[7:0], day[7:0]};
            wb_write(wb_data);
        end
    endtask
    
    // Task to apply one day pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
        end
    endtask
    
    // Task to check last_day_of_year behavior
    // We verify by checking date transitions after ppd
    task check_date_transition(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string scenario);
        reg [31:0] read_data;
        reg [7:0] r_day;
        reg [7:0] r_mon;
        reg [15:0] r_year;
        begin
            wb_read(read_data);
            r_day = read_data[7:0];
            r_mon = read_data[15:8];
            r_year = read_data[31:16];
            
            if (r_day !== exp_day || r_mon !== exp_mon || r_year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] %s: Expected day=%0d mon=%0d year=%0d, got day=%0d mon=%0d year=%0d", 
                       scenario, exp_day, exp_mon, exp_year, r_day, r_mon, r_year);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        reg [31:0] read_data;
        
        // Wait for reset/initialization
        @(negedge i_clk);
        
        // Test 1: december_last_day - December 31, 2023 (not leap year)
        // Set date to Dec 31, 2023
        set_date(8'd31, 8'd12, 16'd2023);
        check_date_transition(8'd31, 8'd12, 16'd2023, "december_last_day_setup");
        
        // Apply PPD - should roll over to Jan 1, 2024
        apply_ppd();
        check_date_transition(8'd1, 8'd1, 16'd2024, "december_last_day_rollover");
        
        // Test 2: december_last_day - December 31, 2024 (leap year)
        // Set date to Dec 31, 2024
        set_date(8'd31, 8'd12, 16'd2024);
        check_date_transition(8'd31, 8'd12, 16'd2024, "december_last_day_leap_setup");
        
        // Apply PPD - should roll over to Jan 1, 2025
        apply_ppd();
        check_date_transition(8'd1, 8'd1, 16'd2025, "december_last_day_leap_rollover");
        
        // Test 3: not_december - November 30, 2023
        // Set date to Nov 30, 2023
        set_date(8'd30, 8'd11, 16'd2023);
        check_date_transition(8'd30, 8'd11, 16'd2023, "not_december_setup");
        
        // Apply PPD - should go to Dec 1, 2023 (not year rollover)
        apply_ppd();
        check_date_transition(8'd1, 8'd12, 16'd2023, "not_december_rollover");
        
        // Test 4: not_december - December 30, 2023 (not last day)
        // Set date to Dec 30, 2023
        set_date(8'd30, 8'd12, 16'd2023);
        check_date_transition(8'd30, 8'd12, 16'd2023, "december_not_last_day_setup");
        
        // Apply PPD - should go to Dec 31, 2023 (not year rollover)
        apply_ppd();
        check_date_transition(8'd31, 8'd12, 16'd2023, "december_not_last_day_rollover");
        
        // Test 5: not_december - January 31, 2023
        // Set date to Jan 31, 2023
        set_date(8'd31, 8'd1, 16'd2023);
        check_date_transition(8'd31, 8'd1, 16'd2023, "january_last_day_setup");
        
        // Apply PPD - should go to Feb 1, 2023 (not year rollover)
        apply_ppd();
        check_date_transition(8'd1, 8'd2, 16'd2023, "january_last_day_rollover");
        
        // Test 6: not_december - February 28, 2023 (non-leap year)
        // Set date to Feb 28, 2023
        set_date(8'd28, 8'd2, 16'd2023);
        check_date_transition(8'd28, 8'd2, 16'd2023, "february_nonleap_setup");
        
        // Apply PPD - should go to Mar 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd3, 16'd2023, "february_nonleap_rollover");
        
        // Test 7: not_december - February 29, 2024 (leap year)
        // Set date to Feb 29, 2024
        set_date(8'd29, 8'd2, 16'd2024);
        check_date_transition(8'd29, 8'd2, 16'd2024, "february_leap_setup");
        
        // Apply PPD - should go to Mar 1, 2024
        apply_ppd();
        check_date_transition(8'd1, 8'd3, 16'd2024, "february_leap_rollover");
        
        // Test 8: not_december - April 30, 2023
        // Set date to Apr 30, 2023
        set_date(8'd30, 8'd4, 16'd2023);
        check_date_transition(8'd30, 8'd4, 16'd2023, "april_last_day_setup");
        
        // Apply PPD - should go to May 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd5, 16'd2023, "april_last_day_rollover");
        
        // Test 9: not_december - June 30, 2023
        // Set date to Jun 30, 2023
        set_date(8'd30, 8'd6, 16'd2023);
        check_date_transition(8'd30, 8'd6, 16'd2023, "june_last_day_setup");
        
        // Apply PPD - should go to Jul 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd7, 16'd2023, "june_last_day_rollover");
        
        // Test 10: not_december - September 30, 2023
        // Set date to Sep 30, 2023
        set_date(8'd30, 8'd9, 16'd2023);
        check_date_transition(8'd30, 8'd9, 16'd2023, "september_last_day_setup");
        
        // Apply PPD - should go to Oct 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd10, 16'd2023, "september_last_day_rollover");
        
        // Test 11: not_december - November 30, 2024
        // Set date to Nov 30, 2024
        set_date(8'd30, 8'd11, 16'd2024);
        check_date_transition(8'd30, 8'd11, 16'd2024, "november_last_day_setup");
        
        // Apply PPD - should go to Dec 1, 2024
        apply_ppd();
        check_date_transition(8'd1, 8'd12, 16'd2024, "november_last_day_rollover");
        
        // Test 12: december_last_day - December 31, 2099 (century non-leap)
        // Set date to Dec 31, 2099
        set_date(8'd31, 8'd12, 16'd2099);
        check_date_transition(8'd31, 8'd12, 16'd2099, "december_last_day_century_setup");
        
        // Apply PPD - should roll over to Jan 1, 2100
        apply_ppd();
        check_date_transition(8'd1, 8'd1, 16'd2100, "december_last_day_century_rollover");
        
        // Test 13: december_last_day - December 31, 2000 (century leap)
        // Set date to Dec 31, 2000
        set_date(8'd31, 8'd12, 16'd2000);
        check_date_transition(8'd31, 8'd12, 16'd2000, "december_last_day_century_leap_setup");
        
        // Apply PPD - should roll over to Jan 1, 2001
        apply_ppd();
        check_date_transition(8'd1, 8'd1, 16'd2001, "december_last_day_century_leap_rollover");
        
        // Test 14: not_december - October 31, 2023
        // Set date to Oct 31, 2023
        set_date(8'd31, 8'd10, 16'd2023);
        check_date_transition(8'd31, 8'd10, 16'd2023, "october_last_day_setup");
        
        // Apply PPD - should go to Nov 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd11, 16'd2023, "october_last_day_rollover");
        
        // Test 15: not_december - August 31, 2023
        // Set date to Aug 31, 2023
        set_date(8'd31, 8'd8, 16'd2023);
        check_date_transition(8'd31, 8'd8, 16'd2023, "august_last_day_setup");
        
        // Apply PPD - should go to Sep 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd9, 16'd2023, "august_last_day_rollover");
        
        // Test 16: not_december - March 31, 2023
        // Set date to Mar 31, 2023
        set_date(8'd31, 8'd3, 16'd2023);
        check_date_transition(8'd31, 8'd3, 16'd2023, "march_last_day_setup");
        
        // Apply PPD - should go to Apr 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd4, 16'd2023, "march_last_day_rollover");
        
        // Test 17: not_december - May 31, 2023
        // Set date to May 31, 2023
        set_date(8'd31, 8'd5, 16'd2023);
        check_date_transition(8'd31, 8'd5, 16'd2023, "may_last_day_setup");
        
        // Apply PPD - should go to Jun 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd6, 16'd2023, "may_last_day_rollover");
        
        // Test 18: not_december - July 31, 2023
        // Set date to Jul 31, 2023
        set_date(8'd31, 8'd7, 16'd2023);
        check_date_transition(8'd31, 8'd7, 16'd2023, "july_last_day_setup");
        
        // Apply PPD - should go to Aug 1, 2023
        apply_ppd();
        check_date_transition(8'd1, 8'd8, 16'd2023, "july_last_day_rollover");
        
        // All tests passed
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

endmodule
