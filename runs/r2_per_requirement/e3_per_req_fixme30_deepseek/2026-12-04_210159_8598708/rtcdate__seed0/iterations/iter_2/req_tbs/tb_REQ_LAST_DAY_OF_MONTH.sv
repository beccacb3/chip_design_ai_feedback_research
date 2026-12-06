`timescale 1ns/1ps

module tb_REQ_LAST_DAY_OF_MONTH;
    // DUT interface signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [31:0] i_wb_data;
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Testbench control
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Wait for initial state
        @(posedge i_clk);
        #1;
        
        // Test scenarios
        test_january_last_day();
        test_february_leap_last_day();
        test_february_nonleap_last_day();
        test_april_last_day();
        test_december_last_day();
        test_invalid_month();
        test_february_leap_not_last_day();
        test_ordinary_non_last_day();
        
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end
    
    // Task to write date via Wishbone
    task write_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] write_data;
        begin
            write_data = {year, month, day};
            
            // Drive write transaction
            @(negedge i_clk);
            i_wb_data = write_data;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            
            // Wait for acknowledge
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Write not acknowledged");
            end
            
            // End write transaction
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            
            // Wait for deassertion
            @(posedge i_clk);
            #1;
            
            // Verify write was successful by reading back
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for acknowledge
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Read not acknowledged after write");
            end
            
            // Sample data after acknowledge
            #1;
            if (o_wb_data[7:0] !== day || o_wb_data[15:8] !== month || o_wb_data[31:16] !== year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Write verification failed: wrote day=%0d month=%0d year=%0d, read day=%0d month=%0d year=%0d",
                       day, month, year, o_wb_data[7:0], o_wb_data[15:8], o_wb_data[31:16]);
            end
            
            // End read transaction
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to read current date
    task read_date(output [7:0] day, output [7:0] month, output [15:0] year);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Read not acknowledged");
            end
            
            #1;
            day = o_wb_data[7:0];
            month = o_wb_data[15:8];
            year = o_wb_data[31:16];
            
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check last_day_of_month behavior
    task check_last_day(input [7:0] day, input [7:0] month, input [15:0] year,
                        input [7:0] exp_next_day, input [7:0] exp_next_month, input [15:0] exp_next_year,
                        input string scenario);
        reg [7:0] read_day;
        reg [7:0] read_month;
        reg [15:0] read_year;
        begin
            // Write the date
            write_date(day, month, year);
            
            // Apply pulse per day
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            #1;
            i_ppd = 0;
            
            // Read back the date
            read_date(read_day, read_month, read_year);
            
            // Check results
            if (read_day !== exp_next_day || read_month !== exp_next_month || read_year !== exp_next_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] %s: Expected day=%0d month=%0d year=%0d, got day=%0d month=%0d year=%0d",
                       scenario, exp_next_day, exp_next_month, exp_next_year, read_day, read_month, read_year);
            end
        end
    endtask
    
    // Test scenarios
    task test_january_last_day();
        begin
            // January 31, 2023 (non-leap year) -> should roll to Feb 1
            check_last_day(8'd31, 8'd1, 16'd2023, 8'd1, 8'd2, 16'd2023, "january_last_day");
        end
    endtask
    
    task test_february_leap_last_day();
        begin
            // February 29, 2024 (leap year) -> should roll to Mar 1
            check_last_day(8'd29, 8'd2, 16'd2024, 8'd1, 8'd3, 16'd2024, "february_leap_last_day");
        end
    endtask
    
    task test_february_nonleap_last_day();
        begin
            // February 28, 2023 (non-leap year) -> should roll to Mar 1
            check_last_day(8'd28, 8'd2, 16'd2023, 8'd1, 8'd3, 16'd2023, "february_nonleap_last_day");
        end
    endtask
    
    task test_april_last_day();
        begin
            // April 30, 2023 -> should roll to May 1
            check_last_day(8'd30, 8'd4, 16'd2023, 8'd1, 8'd5, 16'd2023, "april_last_day");
        end
    endtask
    
    task test_december_last_day();
        begin
            // December 31, 2023 -> should roll to Jan 1, 2024
            check_last_day(8'd31, 8'd12, 16'd2023, 8'd1, 8'd1, 16'd2024, "december_last_day");
        end
    endtask
    
    task test_invalid_month();
        begin
            // Invalid month 13, day 15 -> should not be treated as last day
            // Write invalid month, then apply ppd, day should increment to 16
            check_last_day(8'd15, 8'd13, 16'd2023, 8'd16, 8'd13, 16'd2023, "invalid_month");
        end
    endtask
    
    task test_february_leap_not_last_day();
        begin
            // February 28, 2024 (leap year) -> should NOT roll to Mar 1, should go to Feb 29
            check_last_day(8'd28, 8'd2, 16'd2024, 8'd29, 8'd2, 16'd2024, "february_leap_not_last_day");
        end
    endtask
    
    task test_ordinary_non_last_day();
        begin
            // March 15, 2023 -> should go to March 16
            check_last_day(8'd15, 8'd3, 16'd2023, 8'd16, 8'd3, 16'd2023, "ordinary_non_last_day");
        end
    endtask
    
endmodule
