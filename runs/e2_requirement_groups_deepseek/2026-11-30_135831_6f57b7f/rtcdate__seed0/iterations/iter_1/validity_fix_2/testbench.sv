`timescale 1ns/1ps

module tb_rtcdate;

// DUT signals
logic i_clk;
logic i_ppd;
logic i_wb_cyc, i_wb_stb, i_wb_we;
logic [31:0] i_wb_data;
logic o_wb_ack;
logic o_wb_stall;
logic [31:0] o_wb_data;

// Testbench control
int test_count = 0;
logic [5:0] expected_day;
logic [4:0] expected_mon;
logic [13:0] expected_year;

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

// Task: Initialize signals
task init_signals();
    i_ppd = 0;
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 32'h0;
    expected_day = 6'h01;
    expected_mon = 5'h01;
    expected_year = 14'h2000;
endtask

// Task: Wait for clock edge
task wait_clk();
    @(posedge i_clk);
    #1;
endtask

// Task: Perform Wishbone write
task wb_write(input [31:0] data);
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 1;
    i_wb_data = data;
    @(posedge i_clk);
    #1;
    if (!o_wb_ack) $fatal(1, "[REQ_WISHBONE_WRITE] Write not acknowledged");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 0;
endtask

// Task: Perform Wishbone read
task wb_read();
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (!o_wb_ack) $fatal(1, "[REQ_WISHBONE_READ] Read not acknowledged");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
endtask

// Task: Apply PPD pulse
task apply_ppd();
    @(negedge i_clk);
    i_ppd = 1;
    @(posedge i_clk);
    #1;
    @(negedge i_clk);
    i_ppd = 0;
endtask

// Task: Check current date
task check_date(input string test_name, input [5:0] exp_day, input [4:0] exp_mon, input [13:0] exp_year);
    logic [31:0] expected_data;
    expected_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
    if (o_wb_data !== expected_data) begin
        $fatal(1, "[%s] Date mismatch: expected %h, got %h", test_name, expected_data, o_wb_data);
    end
endtask

// Task: Set date via write
task set_date(input [5:0] day, input [4:0] mon, input [13:0] year);
    logic [31:0] write_data;
    write_data = {2'h0, year, 3'h0, mon, 2'h0, day};
    wb_write(write_data);
    expected_day = day;
    expected_mon = mon;
    expected_year = year;
    wb_read();
    check_date("set_date", expected_day, expected_mon, expected_year);
endtask

// Task: Increment expected date
task increment_expected();
    logic [3:0] day_ones, day_tens;
    logic [3:0] mon_ones, mon_tens;
    logic [3:0] year_ones, year_tens, year_hundreds, year_thousands;
    logic is_leap;
    logic [5:0] last_day;
    
    day_ones = expected_day[3:0];
    day_tens = expected_day[5:4];
    mon_ones = expected_mon[3:0];
    mon_tens = expected_mon[4];
    year_ones = expected_year[3:0];
    year_tens = expected_year[7:4];
    year_hundreds = expected_year[11:8];
    year_thousands = expected_year[13:12];
    
    // Calculate leap year
    is_leap = ((expected_year % 4 == 0) && (expected_year % 100 != 0)) || (expected_year % 400 == 0);
    
    // Determine last day of month
    case (expected_mon)
        5'h01, 5'h03, 5'h05, 5'h07, 5'h08, 5'h0A, 5'h0C: last_day = 6'h31;
        5'h04, 5'h06, 5'h09, 5'h0B: last_day = 6'h30;
        5'h02: last_day = is_leap ? 6'h29 : 6'h28;
        default: last_day = 6'h1F;
    endcase
    
    // Increment day
    if (expected_day == last_day) begin
        expected_day = 6'h01;
        // Increment month
        if (expected_mon == 5'h0C) begin
            expected_mon = 5'h01;
            // Increment year
            if (year_ones == 4'h9) begin
                year_ones = 4'h0;
                if (year_tens == 4'h9) begin
                    year_tens = 4'h0;
                    if (year_hundreds == 4'h9) begin
                        year_hundreds = 4'h0;
                        if (year_thousands == 4'h9) begin
                            year_thousands = 4'h0;
                        end else begin
                            year_thousands = year_thousands + 1;
                        end
                    end else begin
                        year_hundreds = year_hundreds + 1;
                    end
                end else begin
                    year_tens = year_tens + 1;
                end
            end else begin
                year_ones = year_ones + 1;
            end
            expected_year = {year_thousands, year_hundreds, year_tens, year_ones};
        end else begin
            if (mon_ones == 4'h9) begin
                mon_ones = 4'h0;
                mon_tens = mon_tens + 1;
            end else begin
                mon_ones = mon_ones + 1;
            end
            expected_mon = {mon_tens, mon_ones};
        end
    end else begin
        if (day_ones == 4'h9) begin
            day_ones = 4'h0;
            day_tens = day_tens + 1;
        end else begin
            day_ones = day_ones + 1;
        end
        expected_day = {day_tens, day_ones};
    end
endtask

// Test: REQ_DAY_INCREMENT
task test_day_increment();
    // [REQ_DAY_INCREMENT] normal_day_increment
    set_date(6'h15, 5'h01, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("normal_day_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] day_tens_increment
    set_date(6'h19, 5'h01, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("day_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] last_day_reset
    set_date(6'h31, 5'h01, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("last_day_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_MONTH_INCREMENT
task test_month_increment();
    // [REQ_MONTH_INCREMENT] month_increment
    set_date(6'h28, 5'h02, 14'h2001);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("month_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] month_tens_increment
    set_date(6'h30, 5'h09, 14'h2001);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("month_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] year_end_reset
    set_date(6'h31, 5'h0C, 14'h2001);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("year_end_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_YEAR_INCREMENT
task test_year_increment();
    // [REQ_YEAR_INCREMENT] year_ones_increment
    set_date(6'h31, 5'h0C, 14'h2008);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("year_ones_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_tens_increment
    set_date(6'h31, 5'h0C, 14'h2099);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("year_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_hundreds_increment
    set_date(6'h31, 5'h0C, 14'h2999);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("year_hundreds_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_thousands_increment
    set_date(6'h31, 5'h0C, 14'h9999);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("year_thousands_increment", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_MONTH
task test_last_day_of_month();
    // [REQ_LAST_DAY_OF_MONTH] january_last_day
    set_date(6'h31, 5'h01, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("january_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_last_day
    set_date(6'h29, 5'h02, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("february_leap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_nonleap_last_day
    set_date(6'h28, 5'h02, 14'h2001);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("february_nonleap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] april_last_day
    set_date(6'h30, 5'h04, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("april_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] december_last_day
    set_date(6'h31, 5'h0C, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] invalid_month
    set_date(6'h15, 5'h0D, 14'h2000);
    // Invalid month should be corrected to 1
    expected_mon = 5'h01;
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("invalid_month", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_not_last_day
    set_date(6'h28, 5'h02, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("february_leap_not_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] ordinary_non_last_day
    set_date(6'h15, 5'h06, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("ordinary_non_last_day", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_YEAR
task test_last_day_of_year();
    // [REQ_LAST_DAY_OF_YEAR] december_last_day
    set_date(6'h31, 5'h0C, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_YEAR] not_december
    set_date(6'h30, 5'h11, 14'h2000);
    // Invalid month should be corrected to 1
    expected_mon = 5'h01;
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("not_december", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LEAP_YEAR_CALCULATION
task test_leap_year();
    // [REQ_LEAP_YEAR_CALCULATION] leap_year
    set_date(6'h28, 5'h02, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_leap_year
    set_date(6'h28, 5'h02, 14'h2000);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("century_leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_nonleap_year
    set_date(6'h28, 5'h02, 14'h1900);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("century_nonleap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] nonleap_year
    set_date(6'h28, 5'h02, 14'h2001);
    increment_expected();
    apply_ppd();
    wb_read();
    check_date("nonleap_year", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_DAY_VALIDATION
task test_day_validation();
    // [REQ_DAY_VALIDATION] day_zero
    set_date(6'h00, 5'h01, 14'h2000);
    wb_read();
    expected_day = 6'h01;
    check_date("day_zero", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_VALIDATION] day_overflow
    set_date(6'h20, 5'h01, 14'h2000);
    wb_read();
    expected_day = 6'h01;
    check_date("day_overflow", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_VALIDATION] day_bcd_invalid
    set_date(6'h0A, 5'h01, 14'h2000);
    wb_read();
    expected_day = 6'h01;
    check_date("day_bcd_invalid", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_MONTH_VALIDATION
task test_month_validation();
    // [REQ_MONTH_VALIDATION] month_zero
    set_date(6'h01, 5'h00, 14'h2000);
    wb_read();
    expected_mon = 5'h01;
    check_date("month_zero", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_VALIDATION] month_overflow
    set_date(6'h01, 5'h0D, 14'h2000);
    wb_read();
    expected_mon = 5'h01;
    check_date("month_overflow", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_VALIDATION] month_bcd_invalid
    set_date(6'h01, 5'h0A, 14'h2000);
    wb_read();
    expected_mon = 5'h01;
    check_date("month_bcd_invalid", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_YEAR_BCD_VALIDATION
task test_year_validation();
    // [REQ_YEAR_BCD_VALIDATION] year_ones_invalid
    set_date(6'h01, 5'h01, 14'h200A);
    wb_read();
    expected_year = 14'h2000;
    check_date("year_ones_invalid", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_BCD_VALIDATION] year_tens_invalid
    set_date(6'h01, 5'h01, 14'h20A0);
    wb_read();
    expected_year = 14'h2000;
    check_date("year_tens_invalid", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid
    set_date(6'h01, 5'h01, 14'h2A00);
    wb_read();
    expected_year = 14'h2000;
    check_date("year_hundreds_invalid", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_WISHBONE_WRITE
task test_wishbone_write();
    // [REQ_WISHBONE_WRITE] write_day
    set_date(6'h15, 5'h03, 14'h2005);
    wb_read();
    check_date("write_day", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_month
    set_date(6'h01, 5'h07, 14'h2005);
    wb_read();
    check_date("write_month", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_year
    set_date(6'h01, 5'h01, 14'h2010);
    wb_read();
    check_date("write_year", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_day_disabled
    wb_write(32'h00FF0000);
    wb_read();
    check_date("write_day_disabled", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_month_disabled
    wb_write(32'h0000FF00);
    wb_read();
    check_date("write_month_disabled", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_year_disabled
    wb_write(32'h000000FF);
    wb_read();
    check_date("write_year_disabled", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_WRITE] write_all_disabled
    wb_write(32'hFFFFFFFF);
    wb_read();
    check_date("write_all_disabled", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_WISHBONE_READ
task test_wishbone_read();
    // [REQ_WISHBONE_READ] read_operation
    set_date(6'h1A, 5'h0B, 14'h2023);
    wb_read();
    check_date("read_operation", expected_day, expected_mon, expected_year);
    
    // [REQ_WISHBONE_READ] ack_asserted
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (!o_wb_ack) $fatal(1, "[REQ_WISHBONE_READ] ack_asserted: ACK not asserted");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    
    // [REQ_WISHBONE_READ] no_stall
    if (o_wb_stall !== 0) $fatal(1, "[REQ_WISHBONE_READ] no_stall: Stall asserted");
endtask

// Main test sequence
initial begin
    init_signals();
    wait_clk();
    
    test_day_increment();
    test_month_increment();
    test_year_increment();
    test_last_day_of_month();
    test_last_day_of_year();
    test_leap_year();
    test_day_validation();
    test_month_validation();
    test_year_validation();
    test_wishbone_write();
    test_wishbone_read();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "Simulation timeout");
end

endmodule
