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
    
    // Task: Wishbone write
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
    
    // Task: Wishbone read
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
    
    // Task: Set date via Wishbone
    task set_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] wb_data;
        begin
            wb_data = {year[15:0], month[7:0], day[7:0]};
            wb_write(wb_data);
        end
    endtask
    
    // Task: Apply PPD pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
        end
    endtask
    
    // Task: Check last_day_of_year behavior
    // Since last_day_of_year is internal, we verify by observing date transitions
    task check_december_last_day();
        reg [31:0] read_data;
        reg [7:0] day, month;
        reg [15:0] year;
        begin
            // Set date to Dec 31, 2023 (not leap year)
            set_date(8'd31, 8'd12, 16'd2023);
            @(negedge i_clk);
            
            // Apply PPD - should roll over to Jan 1, 2024
            apply_ppd();
            
            // Read back date
            wb_read(read_data);
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            // Verify rollover to Jan 1, 2024
            if (day !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should roll to day 1, got %0d", day);
            if (month !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should roll to month 1, got %0d", month);
            if (year !== 16'd2024) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] December 31 should roll to year 2024, got %0d", year);
            
            // Test leap year December 31, 2024
            set_date(8'd31, 8'd12, 16'd2024);
            @(negedge i_clk);
            apply_ppd();
            
            wb_read(read_data);
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            if (day !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Leap year Dec 31 should roll to day 1, got %0d", day);
            if (month !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Leap year Dec 31 should roll to month 1, got %0d", month);
            if (year !== 16'd2025) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Leap year Dec 31 should roll to year 2025, got %0d", year);
        end
    endtask
    
    // Task: Check not_december behavior
    task check_not_december();
        reg [31:0] read_data;
        reg [7:0] day, month;
        reg [15:0] year;
        begin
            // Test November 30 (month before December)
            set_date(8'd30, 8'd11, 16'd2023);
            @(negedge i_clk);
            apply_ppd();
            
            wb_read(read_data);
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            // Should roll to Dec 1, 2023 (year unchanged)
            if (day !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Nov 30 should roll to day 1, got %0d", day);
            if (month !== 8'd12) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Nov 30 should roll to month 12, got %0d", month);
            if (year !== 16'd2023) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Nov 30 should keep year 2023, got %0d", year);
            
            // Test January 31 (first month)
            set_date(8'd31, 8'd1, 16'd2023);
            @(negedge i_clk);
            apply_ppd();
            
            wb_read(read_data);
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            // Should roll to Feb 1, 2023 (year unchanged)
            if (day !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Jan 31 should roll to day 1, got %0d", day);
            if (month !== 8'd2) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Jan 31 should roll to month 2, got %0d", month);
            if (year !== 16'd2023) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Jan 31 should keep year 2023, got %0d", year);
            
            // Test February 28 (non-leap year, not December)
            set_date(8'd28, 8'd2, 16'd2023);
            @(negedge i_clk);
            apply_ppd();
            
            wb_read(read_data);
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            // Should roll to Mar 1, 2023 (year unchanged)
            if (day !== 8'd1) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 28 should roll to day 1, got %0d", day);
            if (month !== 8'd3) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 28 should roll to month 3, got %0d", month);
            if (year !== 16'd2023) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 28 should keep year 2023, got %0d", year);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        
        // Test scenario: december_last_day
        $display("Testing december_last_day scenario...");
        check_december_last_day();
        
        // Test scenario: not_december
        $display("Testing not_december scenario...");
        check_not_december();
        
        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Test timeout");
    end

endmodule
