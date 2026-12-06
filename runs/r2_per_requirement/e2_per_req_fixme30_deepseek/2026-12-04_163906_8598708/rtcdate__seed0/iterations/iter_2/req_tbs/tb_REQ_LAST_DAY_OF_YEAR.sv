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
            // Wait for write to fully settle in DUT
            @(posedge i_clk);
            @(negedge i_clk);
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
            @(negedge i_clk); // Settle after read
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
            @(negedge i_clk); // Settle after PPD
        end
    endtask
    
    // Task: Check date rollover
    task check_rollover(input [7:0] set_day, input [7:0] set_month, 
                       input [15:0] set_year, input [7:0] exp_day,
                       input [7:0] exp_month, input [15:0] exp_year,
                       input string scenario);
        reg [31:0] read_data;
        reg [7:0] day, month;
        reg [15:0] year;
        begin
            set_date(set_day, set_month, set_year);
            // Extra settling to ensure write is fully registered
            @(negedge i_clk);
            apply_ppd();
            wb_read(read_data);
            
            day = read_data[7:0];
            month = read_data[15:8];
            year = read_data[31:16];
            
            if (day !== exp_day) 
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] %s: expected day %0d, got %0d", scenario, exp_day, day);
            if (month !== exp_month) 
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] %s: expected month %0d, got %0d", scenario, exp_month, month);
            if (year !== exp_year) 
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] %s: expected year %0d, got %0d", scenario, exp_year, year);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Wait for initial settling
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test scenario: december_last_day
        $display("Testing december_last_day scenario...");
        
        // December 31, 2023 (non-leap year) -> Jan 1, 2024
        check_rollover(8'd31, 8'd12, 16'd2023, 8'd1, 8'd1, 16'd2024, "Dec 31 2023");
        
        // December 31, 2024 (leap year) -> Jan 1, 2025
        check_rollover(8'd31, 8'd12, 16'd2024, 8'd1, 8'd1, 16'd2025, "Dec 31 2024");
        
        // Test scenario: not_december
        $display("Testing not_december scenario...");
        
        // November 30, 2023 -> Dec 1, 2023 (year unchanged)
        check_rollover(8'd30, 8'd11, 16'd2023, 8'd1, 8'd12, 16'd2023, "Nov 30 2023");
        
        // January 31, 2023 -> Feb 1, 2023 (year unchanged)
        check_rollover(8'd31, 8'd1, 16'd2023, 8'd1, 8'd2, 16'd2023, "Jan 31 2023");
        
        // February 28, 2023 (non-leap) -> Mar 1, 2023 (year unchanged)
        check_rollover(8'd28, 8'd2, 16'd2023, 8'd1, 8'd3, 16'd2023, "Feb 28 2023");
        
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
