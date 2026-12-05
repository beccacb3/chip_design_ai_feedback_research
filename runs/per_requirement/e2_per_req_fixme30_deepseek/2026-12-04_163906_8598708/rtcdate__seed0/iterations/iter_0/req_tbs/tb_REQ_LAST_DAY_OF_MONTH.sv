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
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, month, day};
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to check last_day_of_month behavior
    // We check by writing a date, then applying i_ppd and observing if
    // the date rolls over correctly (which indicates last_day_of_month was true)
    task check_last_day(input [7:0] day, input [7:0] month, input [15:0] year,
                       input [7:0] exp_day, input [7:0] exp_month, input [15:0] exp_year,
                       input [7:0] test_id);
        begin
            // Write the date
            write_date(day, month, year);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(negedge i_clk);
            i_ppd = 0;
            @(negedge i_clk);
            
            // Read back and check
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            if (o_wb_data[7:0] !== exp_day || 
                o_wb_data[15:8] !== exp_month || 
                o_wb_data[31:16] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Test %0d: Expected day=%0d month=%0d year=%0d, got day=%0d month=%0d year=%0d",
                       test_id, exp_day, exp_month, exp_year,
                       o_wb_data[7:0], o_wb_data[15:8], o_wb_data[31:16]);
            end
            @(negedge i_clk);
        end
    endtask
    
    // Task to check invalid month behavior
    task check_invalid_month();
        begin
            // Write invalid month (13)
            write_date(15, 13, 2024);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(negedge i_clk);
            i_ppd = 0;
            @(negedge i_clk);
            
            // Read back - should not roll over since last_day_of_month is 0
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // With invalid month, day should increment to 16 (not roll over)
            if (o_wb_data[7:0] !== 8'd16 || 
                o_wb_data[15:8] !== 8'd13 || 
                o_wb_data[31:16] !== 16'd2024) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Invalid month test: Expected day=16 month=13 year=2024, got day=%0d month=%0d year=%0d",
                       o_wb_data[7:0], o_wb_data[15:8], o_wb_data[31:16]);
            end
            @(negedge i_clk);
        end
    endtask
    
    // Task to check non-last-day behavior
    task check_not_last_day(input [7:0] day, input [7:0] month, input [15:0] year,
                           input [7:0] test_id);
        begin
            // Write the date
            write_date(day, month, year);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(negedge i_clk);
            i_ppd = 0;
            @(negedge i_clk);
            
            // Read back and check - day should just increment
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            if (o_wb_data[7:0] !== day + 1 || 
                o_wb_data[15:8] !== month || 
                o_wb_data[31:16] !== year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Test %0d: Expected day=%0d month=%0d year=%0d, got day=%0d month=%0d year=%0d",
                       test_id, day+1, month, year,
                       o_wb_data[7:0], o_wb_data[15:8], o_wb_data[31:16]);
            end
            @(negedge i_clk);
        end
    endtask
    
    initial begin
        // Wait for reset/initialization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: january_last_day - Jan 31 should roll to Feb 1
        check_last_day(8'd31, 8'd1, 16'd2024, 8'd1, 8'd2, 16'd2024, 1);
        
        // Test 2: february_leap_last_day - Feb 29 2024 (leap) should roll to Mar 1
        check_last_day(8'd29, 8'd2, 16'd2024, 8'd1, 8'd3, 16'd2024, 2);
        
        // Test 3: february_nonleap_last_day - Feb 28 2023 (non-leap) should roll to Mar 1
        check_last_day(8'd28, 8'd2, 16'd2023, 8'd1, 8'd3, 16'd2023, 3);
        
        // Test 4: april_last_day - Apr 30 should roll to May 1
        check_last_day(8'd30, 8'd4, 16'd2024, 8'd1, 8'd5, 16'd2024, 4);
        
        // Test 5: december_last_day - Dec 31 should roll to Jan 1 next year
        check_last_day(8'd31, 8'd12, 16'd2024, 8'd1, 8'd1, 16'd2025, 5);
        
        // Test 6: invalid_month - Month 13 should not roll over
        check_invalid_month();
        
        // Test 7: february_leap_not_last_day - Feb 28 2024 (leap) should not roll
        check_not_last_day(8'd28, 8'd2, 16'd2024, 7);
        
        // Test 8: ordinary_non_last_day - Regular day should just increment
        check_not_last_day(8'd15, 8'd6, 16'd2024, 8);
        
        // All tests passed
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Testbench timeout");
    end

endmodule
