`timescale 1ns/1ps

module tb_rtcdate;

// DUT interface signals
logic i_clk;
logic i_ppd;
logic i_wb_cyc, i_wb_stb, i_wb_we;
logic [31:0] i_wb_data;
logic o_wb_ack;
logic o_wb_stall;
logic [31:0] o_wb_data;

// Testbench control
int test_count = 0;

// Clock generation
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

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

// Task: Wishbone write with proper timing
task wb_write(input [31:0] data);
    begin
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        // Wait for ack
        wait(o_wb_ack === 1);
        @(negedge i_clk);
        // Deassert control signals
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        // Wait for ack to deassert and allow DUT to process
        @(posedge i_clk);
        @(negedge i_clk);
        @(posedge i_clk);
        @(negedge i_clk);
    end
endtask

// Task: Wishbone read with proper timing
task wb_read(output [31:0] data);
    begin
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        // Wait for ack
        wait(o_wb_ack === 1);
        data = o_wb_data;
        @(negedge i_clk);
        // Deassert control signals
        i_wb_cyc = 0;
        i_wb_stb = 0;
        // Wait for ack to deassert
        @(posedge i_clk);
        @(negedge i_clk);
    end
endtask

// Task: Apply PPD pulse
task ppd_pulse();
    begin
        @(negedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_ppd = 0;
        @(posedge i_clk);
        @(negedge i_clk);
    end
endtask

// Task: Check date
task check_date(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string test_name);
    logic [31:0] read_data;
    logic [7:0] got_day;
    logic [7:0] got_mon;
    logic [15:0] got_year;
    begin
        wb_read(read_data);
        got_day = read_data[7:0];
        got_mon = read_data[15:8];
        got_year = read_data[31:16];
        if (got_day !== exp_day || got_mon !== exp_mon || got_year !== exp_year) begin
            $fatal(1, "FAIL: %s - Expected day=%0d mon=%0d year=%0d, Got day=%0d mon=%0d year=%0d",
                   test_name, exp_day, exp_mon, exp_year, got_day, got_mon, got_year);
        end
        test_count++;
    end
endtask

// Task: Initialize date with verification
task init_date(input [7:0] day, input [7:0] mon, input [15:0] year);
    logic [31:0] wb_data;
    logic [31:0] read_data;
    begin
        wb_data = {year, mon, day};
        wb_write(wb_data);
        // Wait additional cycles for write to settle
        @(posedge i_clk);
        @(negedge i_clk);
        // Verify write took effect
        wb_read(read_data);
        if (read_data[7:0] !== day || read_data[15:8] !== mon || read_data[31:16] !== year) begin
            $fatal(1, "FAIL: Write verification - Expected day=%0d mon=%0d year=%0d, Got day=%0d mon=%0d year=%0d",
                   day, mon, year, read_data[7:0], read_data[15:8], read_data[31:16]);
        end
        test_count++;
    end
endtask

// Test: Basic date increment
task test_basic_increment();
    begin
        init_date(1, 1, 2023);
        ppd_pulse();
        check_date(2, 1, 2023, "Basic increment day");
        
        init_date(31, 1, 2023);
        ppd_pulse();
        check_date(1, 2, 2023, "Month rollover");
        
        init_date(31, 12, 2023);
        ppd_pulse();
        check_date(1, 1, 2024, "Year rollover");
    end
endtask

// Test: Month lengths
task test_month_lengths();
    begin
        // April (30 days)
        init_date(30, 4, 2023);
        ppd_pulse();
        check_date(1, 5, 2023, "April 30-day month");
        
        // February non-leap (28 days)
        init_date(28, 2, 2023);
        ppd_pulse();
        check_date(1, 3, 2023, "February non-leap");
        
        // February leap (29 days)
        init_date(29, 2, 2024);
        ppd_pulse();
        check_date(1, 3, 2024, "February leap");
        
        // December (31 days)
        init_date(31, 12, 2024);
        ppd_pulse();
        check_date(1, 1, 2025, "December rollover");
    end
endtask

// Test: Leap year calculations
task test_leap_years();
    begin
        // Century year not divisible by 400 (1900)
        init_date(28, 2, 1900);
        ppd_pulse();
        check_date(1, 3, 1900, "Century non-leap year");
        
        // Century year divisible by 400 (2000)
        init_date(29, 2, 2000);
        ppd_pulse();
        check_date(1, 3, 2000, "Century leap year");
        
        // Regular leap year (2024)
        init_date(28, 2, 2024);
        ppd_pulse();
        check_date(29, 2, 2024, "Regular leap year Feb 28");
        
        // Non-leap year (2023)
        init_date(28, 2, 2023);
        ppd_pulse();
        check_date(1, 3, 2023, "Non-leap year Feb 28");
    end
endtask

// Test: Date validation and correction
task test_date_correction();
    begin
        // Invalid day (0)
        init_date(0, 1, 2023);
        ppd_pulse();
        check_date(2, 1, 2023, "Day 0 correction");
        
        // Invalid month (0)
        init_date(15, 0, 2023);
        ppd_pulse();
        check_date(16, 1, 2023, "Month 0 correction");
        
        // Invalid month (13)
        init_date(15, 13, 2023);
        ppd_pulse();
        check_date(16, 1, 2023, "Month 13 correction");
        
        // Invalid day for month (32 in January)
        init_date(32, 1, 2023);
        ppd_pulse();
        check_date(2, 2, 2023, "Day 32 in January");
    end
endtask

// Test: Wishbone interface
task test_wishbone();
    logic [31:0] read_data;
    begin
        // Test write and read
        init_date(15, 6, 2025);
        wb_read(read_data);
        if (read_data[7:0] !== 15 || read_data[15:8] !== 6 || read_data[31:16] !== 2025) begin
            $fatal(1, "FAIL: Wishbone read after write");
        end
        test_count++;
        
        // Test stall signal
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: Stall signal should be 0");
        end
        test_count++;
        
        // Test multiple writes
        init_date(1, 1, 2000);
        init_date(31, 12, 2099);
        init_date(15, 7, 2024);
        check_date(15, 7, 2024, "Multiple writes");
    end
endtask

// Test: Consecutive PPD pulses
task test_consecutive_ppd();
    begin
        init_date(28, 2, 2024);
        ppd_pulse();
        check_date(29, 2, 2024, "Leap year day 29");
        ppd_pulse();
        check_date(1, 3, 2024, "March 1 after leap day");
        ppd_pulse();
        check_date(2, 3, 2024, "March 2");
        
        init_date(30, 12, 2023);
        ppd_pulse();
        check_date(31, 12, 2023, "Dec 31");
        ppd_pulse();
        check_date(1, 1, 2024, "Jan 1 new year");
    end
endtask

// Test: Boundary values
task test_boundaries();
    begin
        // Year 0
        init_date(1, 1, 0);
        ppd_pulse();
        check_date(2, 1, 0, "Year 0");
        
        // Year 9999
        init_date(31, 12, 9999);
        ppd_pulse();
        check_date(1, 1, 10000, "Year 9999 rollover");
        
        // Maximum day value
        init_date(255, 12, 2023);
        ppd_pulse();
        check_date(1, 1, 2024, "Max day value");
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    i_ppd = 0;
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 0;
    
    // Wait for clock stabilization
    repeat (2) @(posedge i_clk);
    
    // Run tests
    test_basic_increment();
    test_month_lengths();
    test_leap_years();
    test_date_correction();
    test_wishbone();
    test_consecutive_ppd();
    test_boundaries();
    
    // Report results
    $display("ALL TESTS PASSED");
    $display("Total checks: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
