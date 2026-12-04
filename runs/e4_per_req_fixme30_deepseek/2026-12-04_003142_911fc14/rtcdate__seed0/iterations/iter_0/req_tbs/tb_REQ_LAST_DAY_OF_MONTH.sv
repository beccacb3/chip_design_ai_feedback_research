`timescale 1ns/1ps

module tb_REQ_LAST_DAY_OF_MONTH;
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
    
    // Task to write date via Wishbone
    task write_date(input [7:0] day, input [7:0] month, input [15:0] year);
        begin
            @(negedge i_clk);
            i_wb_data = {year, month, day};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to check last_day_of_month behavior
    // We check by writing date, then applying i_ppd and observing if date rolls over
    task check_last_day(input [7:0] day, input [7:0] month, input [15:0] year,
                        input expected_rollover, input string test_name);
        reg [7:0] exp_day, exp_mon;
        reg [15:0] exp_year;
        begin
            // Write the date
            write_date(day, month, year);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            
            // Calculate expected result
            if (expected_rollover) begin
                if (month == 12) begin
                    exp_day = 1;
                    exp_mon = 1;
                    exp_year = year + 1;
                end else begin
                    exp_day = 1;
                    exp_mon = month + 1;
                    exp_year = year;
                end
            end else begin
                exp_day = day + 1;
                exp_mon = month;
                exp_year = year;
            end
            
            // Read back and check
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            if (o_wb_data[7:0] !== exp_day) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] %s: day mismatch, expected %0d got %0d", 
                       test_name, exp_day, o_wb_data[7:0]);
            end
            if (o_wb_data[15:8] !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] %s: month mismatch, expected %0d got %0d", 
                       test_name, exp_mon, o_wb_data[15:8]);
            end
            if (o_wb_data[31:16] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] %s: year mismatch, expected %0d got %0d", 
                       test_name, exp_year, o_wb_data[31:16]);
            end
        end
    endtask
    
    // Test invalid month behavior
    task check_invalid_month();
        reg [7:0] day, month;
        reg [15:0] year;
        begin
            // Write invalid month (13)
            write_date(15, 13, 2024);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
            
            // Read back
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // For invalid month, last_day_of_month should be 0, so day should increment
            if (o_wb_data[7:0] !== 8'd16) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] invalid_month: day mismatch, expected 16 got %0d", 
                       o_wb_data[7:0]);
            end
            if (o_wb_data[15:8] !== 8'd13) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] invalid_month: month mismatch, expected 13 got %0d", 
                       o_wb_data[15:8]);
            end
        end
    endtask
    
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        
        // Test 1: January last day (31 days)
        check_last_day(31, 1, 2024, 1, "january_last_day");
        
        // Test 2: February leap year last day (29 days)
        check_last_day(29, 2, 2024, 1, "february_leap_last_day");
        
        // Test 3: February non-leap year last day (28 days)
        check_last_day(28, 2, 2023, 1, "february_nonleap_last_day");
        
        // Test 4: April last day (30 days)
        check_last_day(30, 4, 2024, 1, "april_last_day");
        
        // Test 5: December last day (31 days, year rollover)
        check_last_day(31, 12, 2024, 1, "december_last_day");
        
        // Test 6: Invalid month
        check_invalid_month();
        
        // Test 7: February leap year not last day (28th in leap year)
        check_last_day(28, 2, 2024, 0, "february_leap_not_last_day");
        
        // Test 8: Ordinary non-last day (e.g., January 15)
        check_last_day(15, 1, 2024, 0, "ordinary_non_last_day");
        
        // All tests passed
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Testbench timeout");
    end

endmodule
