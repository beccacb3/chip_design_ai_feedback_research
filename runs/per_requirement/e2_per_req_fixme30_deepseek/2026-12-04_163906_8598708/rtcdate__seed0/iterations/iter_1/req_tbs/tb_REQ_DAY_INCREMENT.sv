`timescale 1ns/1ps

module tb_REQ_DAY_INCREMENT;
    // DUT interface signals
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
    
    // Clock generation - 10ns period
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone (stimulus applied after clock edge)
    task write_date(input [7:0] day, input [7:0] month, input [15:0] year);
        begin
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, month, day};
            @(negedge i_clk);
            #1;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_cyc = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Read date via Wishbone (sample after clock edge)
    task read_date(output [31:0] data);
        begin
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            data = o_wb_data;
            @(negedge i_clk);
            #1;
            i_wb_stb = 0;
            i_wb_cyc = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Apply one day pulse (asserted between clock edges)
    task apply_ppd();
        begin
            @(negedge i_clk);
            #1;
            i_ppd = 1;
            #4;  // Hold for 4ns, deassert before next edge
            i_ppd = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Check current date
    task check_date(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string scenario);
        reg [31:0] read_data;
        reg [7:0] day;
        reg [7:0] mon;
        reg [15:0] year;
        begin
            read_date(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            year = read_data[31:16];
            
            if (day !== exp_day) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Day mismatch. Expected %02d, got %02d", scenario, exp_day, day);
            end
            if (mon !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Month mismatch. Expected %02d, got %02d", scenario, exp_mon, mon);
            end
            if (year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Year mismatch. Expected %04d, got %04d", scenario, exp_year, year);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for initialization
        #20;
        
        // Scenario: normal_day_increment
        // Set date to 2024-01-15 (mid-month)
        write_date(8'h15, 8'h01, 16'h2024);
        check_date(8'h15, 8'h01, 16'h2024, "normal_day_increment setup");
        
        // Apply one day pulse
        apply_ppd();
        check_date(8'h16, 8'h01, 16'h2024, "normal_day_increment");
        
        // Apply another day pulse
        apply_ppd();
        check_date(8'h17, 8'h01, 16'h2024, "normal_day_increment second");
        
        // Scenario: day_tens_increment
        // Set date to 2024-01-09 (ones digit 9)
        write_date(8'h09, 8'h01, 16'h2024);
        check_date(8'h09, 8'h01, 16'h2024, "day_tens_increment setup");
        
        // Apply one day pulse - should go to 10
        apply_ppd();
        check_date(8'h10, 8'h01, 16'h2024, "day_tens_increment");
        
        // Set date to 2024-01-19 (ones digit 9, tens digit 1)
        write_date(8'h19, 8'h01, 16'h2024);
        check_date(8'h19, 8'h01, 16'h2024, "day_tens_increment setup2");
        
        // Apply one day pulse - should go to 20
        apply_ppd();
        check_date(8'h20, 8'h01, 16'h2024, "day_tens_increment second");
        
        // Scenario: last_day_reset
        // Test January 31st (31-day month)
        write_date(8'h31, 8'h01, 16'h2024);
        check_date(8'h31, 8'h01, 16'h2024, "last_day_reset setup Jan");
        
        // Apply one day pulse - should go to Feb 1
        apply_ppd();
        check_date(8'h01, 8'h02, 16'h2024, "last_day_reset Jan->Feb");
        
        // Test February 28th in non-leap year (2023)
        write_date(8'h28, 8'h02, 16'h2023);
        check_date(8'h28, 8'h02, 16'h2023, "last_day_reset setup Feb non-leap");
        
        // Apply one day pulse - should go to Mar 1
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2023, "last_day_reset Feb->Mar non-leap");
        
        // Test February 29th in leap year (2024)
        write_date(8'h29, 8'h02, 16'h2024);
        check_date(8'h29, 8'h02, 16'h2024, "last_day_reset setup Feb leap");
        
        // Apply one day pulse - should go to Mar 1
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "last_day_reset Feb->Mar leap");
        
        // Test April 30th (30-day month)
        write_date(8'h30, 8'h04, 16'h2024);
        check_date(8'h30, 8'h04, 16'h2024, "last_day_reset setup Apr");
        
        // Apply one day pulse - should go to May 1
        apply_ppd();
        check_date(8'h01, 8'h05, 16'h2024, "last_day_reset Apr->May");
        
        // Test December 31st (end of year)
        write_date(8'h31, 8'h12, 16'h2024);
        check_date(8'h31, 8'h12, 16'h2024, "last_day_reset setup Dec");
        
        // Apply one day pulse - should go to Jan 1, 2025
        apply_ppd();
        check_date(8'h01, 8'h01, 16'h2025, "last_day_reset Dec->Jan year rollover");
        
        // All tests passed
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
