`timescale 1ns/1ps

module tb_rtcdate;

// DUT interface signals
logic i_clk = 0;
logic i_ppd = 0;
logic i_wb_cyc = 0;
logic i_wb_stb = 0;
logic i_wb_we = 0;
logic [31:0] i_wb_data = 32'h0;
logic o_wb_ack;
logic o_wb_stall;
logic [31:0] o_wb_data;

// Testbench internal signals
logic [7:0] exp_day, exp_mon;
logic [15:0] exp_year;
logic [31:0] read_data;
int test_count = 0;

// Clock generation - 10ns period
always #5 i_clk = ~i_clk;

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

// Task: Perform Wishbone write with proper timing
task wb_write(input [31:0] data);
    begin
        // Drive control signals at negedge
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        
        // Wait for DUT to sample and generate ack
        @(posedge i_clk);
        // Wait for ack to settle
        @(posedge i_clk);
        // Sample ack at negedge after DUT updates it
        @(negedge i_clk);
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: Write not acknowledged");
        end
        
        // Deassert control signals at next negedge
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Wait one more cycle to ensure deassertion is sampled
        @(posedge i_clk);
        @(negedge i_clk);
    end
endtask

// Task: Perform Wishbone read
task wb_read(output [31:0] data);
    begin
        // Drive control signals at negedge
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        
        // Wait for DUT to sample and generate ack
        @(posedge i_clk);
        // Wait for ack to settle
        @(posedge i_clk);
        // Sample ack and data at negedge after DUT updates them
        @(negedge i_clk);
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: Read not acknowledged");
        end
        data = o_wb_data;
        
        // Deassert control signals at next negedge
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        
        // Wait one more cycle to ensure deassertion is sampled
        @(posedge i_clk);
        @(negedge i_clk);
    end
endtask

// Task: Set date via Wishbone
task set_date(input [7:0] day, input [7:0] mon, input [15:0] year);
    begin
        wb_write({year, mon, day});
        exp_day = day;
        exp_mon = mon;
        exp_year = year;
        #1;
        wb_read(read_data);
        if (read_data[7:0] !== exp_day || 
            read_data[15:8] !== exp_mon || 
            read_data[31:16] !== exp_year) begin
            $fatal(1, "FAIL: Date write/read mismatch. Expected %0d/%0d/%0d, Got %0d/%0d/%0d",
                   exp_day, exp_mon, exp_year, read_data[7:0], read_data[15:8], read_data[31:16]);
        end
    end
endtask

// Task: Apply one day pulse
task pulse_day();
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

// Function: Check if year is leap
function automatic logic is_leap(input [15:0] year);
    begin
        is_leap = ((year % 4 == 0) && (year % 100 != 0)) || (year % 400 == 0);
    end
endfunction

// Function: Get days in month
function automatic int days_in_month(input [7:0] mon, input [15:0] year);
    begin
        case (mon)
            1, 3, 5, 7, 8, 10, 12: days_in_month = 31;
            4, 6, 9, 11: days_in_month = 30;
            2: days_in_month = is_leap(year) ? 29 : 28;
            default: days_in_month = 0;
        endcase
    end
endfunction

// Task: Advance expected date by one day
task advance_expected();
    begin
        if (exp_day < days_in_month(exp_mon, exp_year)) begin
            exp_day = exp_day + 1;
        end else begin
            exp_day = 1;
            if (exp_mon < 12) begin
                exp_mon = exp_mon + 1;
            end else begin
                exp_mon = 1;
                exp_year = exp_year + 1;
            end
        end
    end
endtask

// Task: Verify current date
task verify_date();
    begin
        wb_read(read_data);
        if (read_data[7:0] !== exp_day || 
            read_data[15:8] !== exp_mon || 
            read_data[31:16] !== exp_year) begin
            $fatal(1, "FAIL: Date mismatch. Expected %0d/%0d/%0d, Got %0d/%0d/%0d",
                   exp_day, exp_mon, exp_year, read_data[7:0], read_data[15:8], read_data[31:16]);
        end
        test_count++;
    end
endtask

// Initial block for test sequence
initial begin
    // Wait for initialization
    #20;
    
    // Test 1: Set initial date (don't assume reset value)
    set_date(1, 1, 2000);
    
    // Test 2: Write and read various dates
    set_date(15, 6, 2023);
    verify_date();
    
    set_date(31, 12, 2023);
    verify_date();
    
    set_date(29, 2, 2024); // Leap year
    verify_date();
    
    set_date(28, 2, 2023); // Non-leap year
    verify_date();
    
    // Test 3: Day increment - normal month
    set_date(15, 6, 2023);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 4: Day increment - end of month (30-day month)
    set_date(30, 4, 2023);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 5: Day increment - end of month (31-day month)
    set_date(31, 1, 2023);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 6: Day increment - end of year
    set_date(31, 12, 2023);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 7: Leap year February
    set_date(28, 2, 2024);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 8: Non-leap year February
    set_date(28, 2, 2023);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 9: Century year (not leap)
    set_date(28, 2, 1900);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 10: 400-year century (leap)
    set_date(28, 2, 2000);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 11: Multiple consecutive days
    set_date(27, 2, 2024);
    for (int i = 0; i < 5; i++) begin
        pulse_day();
        advance_expected();
    end
    verify_date();
    
    // Test 12: Multiple days across year boundary
    set_date(29, 12, 2023);
    for (int i = 0; i < 5; i++) begin
        pulse_day();
        advance_expected();
    end
    verify_date();
    
    // Test 13: Invalid date correction (day > 31)
    set_date(32, 1, 2023);
    // RTL should correct to valid date
    wb_read(read_data);
    if (read_data[7:0] > 31) begin
        $fatal(1, "FAIL: Invalid day not corrected");
    end
    exp_day = read_data[7:0];
    exp_mon = read_data[15:8];
    exp_year = read_data[31:16];
    test_count++;
    
    // Test 14: Invalid month correction (month > 12)
    set_date(15, 13, 2023);
    wb_read(read_data);
    if (read_data[15:8] > 12) begin
        $fatal(1, "FAIL: Invalid month not corrected");
    end
    exp_day = read_data[7:0];
    exp_mon = read_data[15:8];
    exp_year = read_data[31:16];
    test_count++;
    
    // Test 15: Wishbone stall signal
    if (o_wb_stall !== 0) begin
        $fatal(1, "FAIL: Stall signal should always be 0");
    end
    test_count++;
    
    // Test 16: Multiple writes without pulses
    set_date(1, 1, 2020);
    set_date(2, 2, 2021);
    set_date(3, 3, 2022);
    verify_date();
    
    // Test 17: Write then pulse sequence
    set_date(31, 12, 2099);
    pulse_day();
    advance_expected();
    verify_date();
    
    // Test 18: Long sequence of days
    set_date(1, 1, 2024);
    for (int i = 0; i < 366; i++) begin
        pulse_day();
        advance_expected();
    end
    verify_date();
    
    // Test 19: Verify ack behavior for consecutive transactions
    set_date(1, 1, 2025);
    wb_read(read_data);
    wb_read(read_data);
    wb_read(read_data);
    test_count++;
    
    // Test 20: Check year rollover from 9999 to 10000 (if supported)
    set_date(31, 12, 9999);
    pulse_day();
    advance_expected();
    verify_date();
    
    $display("ALL TESTS PASSED");
    $display("Total checks performed: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
