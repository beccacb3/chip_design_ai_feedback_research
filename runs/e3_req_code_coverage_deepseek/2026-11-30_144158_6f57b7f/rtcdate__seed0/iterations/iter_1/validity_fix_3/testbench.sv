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
    if (o_wb_ack !== 1) $fatal(1, "[REQ_WISHBONE_WRITE] Write ack not asserted");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 0;
    // Wait for write to settle and validation to complete
    wait_clk();
    wait_clk();
endtask

// Task: Perform Wishbone read
task wb_read();
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (o_wb_ack !== 1) $fatal(1, "[REQ_WISHBONE_READ] Read ack not asserted");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    // Wait for read to settle
    wait_clk();
endtask

// Task: Apply PPD pulse
task apply_ppd();
    @(negedge i_clk);
    i_ppd = 1;
    @(posedge i_clk);
    #1;
    @(negedge i_clk);
    i_ppd = 0;
    // Wait for increment logic to settle
    wait_clk();
endtask

// Task: Check current date
task check_date(input string test_name, input [5:0] exp_day, input [4:0] exp_mon, input [13:0] exp_year);
    logic [31:0] expected_data;
    expected_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
    if (o_wb_data !== expected_data) begin
        $fatal(1, "[%s] Date mismatch: expected %h, got %h", test_name, expected_data, o_wb_data);
    end
endtask

// Task: Set date via write (BCD encoded)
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

// Function: Check if year is leap
function automatic logic is_leap_year(input [13:0] year);
    logic div4, div100, div400;
    div4 = (year % 4 == 0);
    div100 = (year % 100 == 0);
    div400 = (year % 400 == 0);
    is_leap_year = div4 && (!div100 || div400);
endfunction

// Function: Get last day of month in BCD
function automatic logic [5:0] get_last_day(input [4:0] mon, input logic leap);
    case (mon)
        5'h01, 5'h03, 5'h05, 5'h07, 5'h08, 5'h0A, 5'h0C: get_last_day = 6'h31;
        5'h04, 5'h06, 5'h09, 5'h0B: get_last_day = 6'h30;
        5'h02: get_last_day = leap ? 6'h29 : 6'h28;
        default: get_last_day = 6'h31;
    endcase
endfunction

// Function: Increment BCD digit
function automatic logic [3:0] inc_bcd_digit(input [3:0] digit);
    if (digit == 4'h9)
        inc_bcd_digit = 4'h0;
    else
        inc_bcd_digit = digit + 1;
endfunction

// Task: Increment expected date (BCD aware)
task increment_expected();
    logic [5:0] new_day;
    logic [4:0] new_mon;
    logic [13:0] new_year;
    logic leap;
    logic [5:0] last_day;
    logic carry;
    
    leap = is_leap_year(expected_year);
    last_day = get_last_day(expected_mon, leap);
    
    // Increment day (BCD)
    new_day = expected_day;
    carry = 0;
    if (new_day[3:0] == 4'h9) begin
        new_day[3:0] = 4'h0;
        if (new_day[5:4] == 2'h3) begin
            new_day[5:4] = 2'h0;
            carry = 1;
        end else begin
            new_day[5:4] = new_day[5:4] + 1;
        end
    end else begin
        new_day[3:0] = new_day[3:0] + 1;
    end
    
    // Check if last day of month
    if (expected_day == last_day) begin
        new_day = 6'h01;
        if (expected_mon == 5'h12) begin
            new_mon = 5'h01;
            // Increment year (BCD)
            new_year = expected_year;
            if (new_year[3:0] == 4'h9) begin
                new_year[3:0] = 4'h0;
                if (new_year[7:4] == 4'h9) begin
                    new_year[7:4] = 4'h0;
                    if (new_year[11:8] == 4'h9) begin
                        new_year[11:8] = 4'h0;
                        if (new_year[13:12] == 2'h9) begin
                            new_year[13:12] = 2'h0;
                        end else begin
                            new_year[13:12] = new_year[13:12] + 1;
                        end
                    end else begin
                        new_year[11:8] = new_year[11:8] + 1;
                    end
                end else begin
                    new_year[7:4] = new_year[7:4] + 1;
                end
            end else begin
                new_year[3:0] = new_year[3:0] + 1;
            end
        end else begin
            // Increment month (BCD)
            new_mon = expected_mon;
            if (new_mon[3:0] == 4'h9) begin
                new_mon[3:0] = 4'h0;
                new_mon[4] = 1;
            end else begin
                new_mon[3:0] = new_mon[3:0] + 1;
            end
            new_year = expected_year;
        end
    end else begin
        new_mon = expected_mon;
        new_year = expected_year;
    end
    
    expected_day = new_day;
    expected_mon = new_mon;
    expected_year = new_year;
endtask

// Test: REQ_DAY_INCREMENT
task test_day_increment();
    // [REQ_DAY_INCREMENT] normal_day_increment
    set_date(6'h15, 5'h03, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("normal_day_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] day_tens_increment
    set_date(6'h09, 5'h03, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("day_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] last_day_reset
    set_date(6'h31, 5'h03, 14'h2023); // March 31
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("last_day_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_MONTH_INCREMENT
task test_month_increment();
    // [REQ_MONTH_INCREMENT] month_increment
    set_date(6'h31, 5'h01, 14'h2023); // January 31
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("month_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] month_tens_increment
    set_date(6'h09, 5'h09, 14'h2023); // September 9
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("month_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] year_end_reset
    set_date(6'h31, 5'h12, 14'h2023); // December 31
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_end_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_YEAR_INCREMENT
task test_year_increment();
    // [REQ_YEAR_INCREMENT] year_ones_increment
    set_date(6'h31, 5'h12, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_ones_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_tens_increment
    set_date(6'h31, 5'h12, 14'h2099);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_hundreds_increment
    set_date(6'h31, 5'h12, 14'h2999);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_hundreds_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_thousands_increment
    set_date(6'h31, 5'h12, 14'h9999);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_thousands_increment", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_MONTH
task test_last_day_of_month();
    // [REQ_LAST_DAY_OF_MONTH] january_last_day
    set_date(6'h31, 5'h01, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("january_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_last_day
    set_date(6'h29, 5'h02, 14'h2024); // Feb 29 leap year
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_leap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_nonleap_last_day
    set_date(6'h28, 5'h02, 14'h2023); // Feb 28 non-leap
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_nonleap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] april_last_day
    set_date(6'h30, 5'h04, 14'h2023); // April 30
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("april_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] december_last_day
    set_date(6'h31, 5'h12, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] invalid_month
    set_date(6'h01, 5'h13, 14'h2023); // Invalid month 13
    // Should be corrected to month 1
    wb_read();
    if (o_wb_data[12:8] !== 5'h01) $fatal(1, "[REQ_LAST_DAY_OF_MONTH] invalid_month: month not corrected");
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_not_last_day
    set_date(6'h28, 5'h02, 14'h2024); // Feb 28 leap year
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_leap_not_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] ordinary_non_last_day
    set_date(6'h10, 5'h05, 14'h2023); // May 10
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("ordinary_non_last_day", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_YEAR
task test_last_day_of_year();
    // [REQ_LAST_DAY_OF_YEAR] december_last_day
    set_date(6'h31, 5'h12, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_YEAR] not_december
    set_date(6'h30, 5'h11, 14'h2023); // November 30
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("not_december", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LEAP_YEAR_CALCULATION
task test_leap_year();
    // [REQ_LEAP_YEAR_CALCULATION] leap_year
    set_date(6'h29, 5'h02, 14'h2024); // Feb 29 2024 (leap)
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_leap_year
    set_date(6'h29, 5'h02, 14'h2000); // Feb 29 2000 (leap century)
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("century_leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_nonleap_year
    set_date(6'h28, 5'h02, 14'h1900); // Feb 28 1900 (non-leap century)
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("century_nonleap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] nonleap_year
    set_date(6'h28, 5'h02, 14'h2023); // Feb 28 2023 (non-leap)
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("nonleap_year", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_DAY_VALIDATION
task test_day_validation();
    // [REQ_DAY_VALIDATION] day_zero
    set_date(6'h00, 5'h05, 14'h2023);
    wb_read();
    if (o_wb_data[5:0] !== 6'h01) $fatal(1, "[REQ_DAY_VALIDATION] day_zero: day not reset to 1");
    
    // [REQ_DAY_VALIDATION] day_overflow
    set_date(6'h32, 5'h05, 14'h2023); // Day 32
    wb_read();
    if (o_wb_data[5:0] !== 6'h01) $fatal(1, "[REQ_DAY_VALIDATION] day_overflow: day not reset to 1");
    
    // [REQ_DAY_VALIDATION] day_bcd_invalid
    set_date(6'h0A, 5'h05, 14'h2023); // Day 10 (BCD invalid)
    wb_read();
    if (o_wb_data[5:0] !== 6'h01) $fatal(1, "[REQ_DAY_VALIDATION] day_bcd_invalid: day not reset to 1");
endtask

// Test: REQ_MONTH_VALIDATION
task test_month_validation();
    // [REQ_MONTH_VALIDATION] month_zero
    set_date(6'h01, 5'h00, 14'h2023);
    wb_read();
    if (o_wb_data[12:8] !== 5'h01) $fatal(1, "[REQ_MONTH_VALIDATION] month_zero: month not reset to 1");
    
    // [REQ_MONTH_VALIDATION] month_overflow
    set_date(6'h01, 5'h13, 14'h2023); // Month 13
    wb_read();
    if (o_wb_data[12:8] !== 5'h01) $fatal(1, "[REQ_MONTH_VALIDATION] month_overflow: month not reset to 1");
    
    // [REQ_MONTH_VALIDATION] month_bcd_invalid
    set_date(6'h01, 5'h0A, 14'h2023); // Month 10 (BCD invalid)
    wb_read();
    if (o_wb_data[12:8] !== 5'h01) $fatal(1, "[REQ_MONTH_VALIDATION] month_bcd_invalid: month not reset to 1");
endtask

// Test: REQ_YEAR_BCD_VALIDATION
task test_year_validation();
    // [REQ_YEAR_BCD_VALIDATION] year_ones_invalid
    set_date(6'h01, 5'h01, 14'h200A);
    wb_read();
    if (o_wb_data[3:0] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_ones_invalid: ones digit not reset");
    
    // [REQ_YEAR_BCD_VALIDATION] year_tens_invalid
    set_date(6'h01, 5'h01, 14'h20A0);
    wb_read();
    if (o_wb_data[7:4] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_tens_invalid: tens digit not reset");
    
    // [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid
    set_date(6'h01, 5'h01, 14'h2A00);
    wb_read();
    if (o_wb_data[11:8] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: hundreds digit not reset");
endtask

// Test: REQ_WISHBONE_WRITE
task test_wishbone_write();
    // [REQ_WISHBONE_WRITE] write_day
    set_date(6'h15, 5'h03, 14'h2023);
    wb_write(32'h00000315);
    wb_read();
    if (o_wb_data[5:0] !== 6'h15) $fatal(1, "[REQ_WISHBONE_WRITE] write_day: day not updated");
    
    // [REQ_WISHBONE_WRITE] write_month
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'h00000301);
    wb_read();
    if (o_wb_data[12:8] !== 5'h03) $fatal(1, "[REQ_WISHBONE_WRITE] write_month: month not updated");
    
    // [REQ_WISHBONE_WRITE] write_year
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'h20240001);
    wb_read();
    if (o_wb_data[29:16] !== 14'h2024) $fatal(1, "[REQ_WISHBONE_WRITE] write_year: year not updated");
    
    // [REQ_WISHBONE_WRITE] write_day_disabled
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'h202403FF);
    wb_read();
    if (o_wb_data[5:0] !== 6'h01) $fatal(1, "[REQ_WISHBONE_WRITE] write_day_disabled: day should not update");
    
    // [REQ_WISHBONE_WRITE] write_month_disabled
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'h2024FF01);
    wb_read();
    if (o_wb_data[12:8] !== 5'h01) $fatal(1, "[REQ_WISHBONE_WRITE] write_month_disabled: month should not update");
    
    // [REQ_WISHBONE_WRITE] write_year_disabled
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'hFFFF0301);
    wb_read();
    if (o_wb_data[29:16] !== 14'h2023) $fatal(1, "[REQ_WISHBONE_WRITE] write_year_disabled: year should not update");
    
    // [REQ_WISHBONE_WRITE] write_all_disabled
    set_date(6'h01, 5'h01, 14'h2023);
    wb_write(32'hFFFFFFFF);
    wb_read();
    if (o_wb_data[5:0] !== 6'h01 || o_wb_data[12:8] !== 5'h01 || o_wb_data[29:16] !== 14'h2023)
        $fatal(1, "[REQ_WISHBONE_WRITE] write_all_disabled: registers should not update");
endtask

// Test: REQ_WISHBONE_READ
task test_wishbone_read();
    // [REQ_WISHBONE_READ] read_operation
    set_date(6'h15, 5'h03, 14'h2023);
    wb_read();
    check_date("read_operation", 6'h15, 5'h03, 14'h2023);
    
    // [REQ_WISHBONE_READ] ack_asserted
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (o_wb_ack !== 1) $fatal(1, "[REQ_WISHBONE_READ] ack_asserted: ack not high");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    wait_clk();
    
    // [REQ_WISHBONE_READ] no_stall
    if (o_wb_stall !== 0) $fatal(1, "[REQ_WISHBONE_READ] no_stall: stall should be 0");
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
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
