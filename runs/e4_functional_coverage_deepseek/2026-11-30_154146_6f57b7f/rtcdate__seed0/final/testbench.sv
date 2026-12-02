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

// Function: Convert BCD to binary
function automatic [13:0] bcd_to_binary(input [13:0] bcd);
    bcd_to_binary = (bcd[13:12] * 1000) + (bcd[11:8] * 100) + 
                    (bcd[7:4] * 10) + bcd[3:0];
endfunction

// Function: Check if year is leap year
function automatic logic is_leap_year(input [13:0] year_bcd);
    logic [13:0] year_bin;
    year_bin = bcd_to_binary(year_bcd);
    is_leap_year = ((year_bin % 4 == 0) && (year_bin % 100 != 0)) || 
                   (year_bin % 400 == 0);
endfunction

// Task: Initialize signals
task init_signals();
    i_ppd = 0;
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 32'h0;
    expected_day = 6'd1;
    expected_mon = 5'd1;
    expected_year = 14'h2000; // BCD 2000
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
    i_wb_data = 32'h0;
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
        $fatal(1, "[%s] Date mismatch: expected day=%0d mon=%0d year=%0d, got day=%0d mon=%0d year=%0d", 
               test_name, exp_day, exp_mon, exp_year, 
               o_wb_data[5:0], o_wb_data[12:8], o_wb_data[29:16]);
    end
endtask

// Task: Set date via write (using BCD values)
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

// Task: Increment expected date (BCD arithmetic)
task increment_expected();
    logic [3:0] day_ones, day_tens;
    logic [3:0] mon_ones, mon_tens;
    logic [3:0] year_ones, year_tens, year_hundreds, year_thousands;
    logic is_leap;
    logic [4:0] last_day;
    
    day_ones = expected_day[3:0];
    day_tens = expected_day[5:4];
    mon_ones = expected_mon[3:0];
    mon_tens = expected_mon[4];
    year_ones = expected_year[3:0];
    year_tens = expected_year[7:4];
    year_hundreds = expected_year[11:8];
    year_thousands = expected_year[13:12];
    
    // Calculate leap year from BCD year using proper conversion
    is_leap = is_leap_year(expected_year);
    
    // Determine last day of month
    case (expected_mon)
        5'h1, 5'h3, 5'h5, 5'h7, 5'h8, 5'hA, 5'hC: last_day = 5'h31;
        5'h4, 5'h6, 5'h9, 5'hB: last_day = 5'h30;
        5'h2: last_day = is_leap ? 5'h29 : 5'h28;
        default: last_day = 5'h31;
    endcase
    
    // Increment day (BCD)
    if (expected_day == last_day) begin
        expected_day = 6'h1;
        // Increment month (BCD)
        if (expected_mon == 5'hC) begin
            expected_mon = 5'h1;
            // Increment year (BCD)
            year_ones = year_ones + 1;
            if (year_ones > 9) begin
                year_ones = 0;
                year_tens = year_tens + 1;
                if (year_tens > 9) begin
                    year_tens = 0;
                    year_hundreds = year_hundreds + 1;
                    if (year_hundreds > 9) begin
                        year_hundreds = 0;
                        year_thousands = year_thousands + 1;
                        if (year_thousands > 9) year_thousands = 0;
                    end
                end
            end
            expected_year = {year_thousands, year_hundreds, year_tens, year_ones};
        end else begin
            mon_ones = mon_ones + 1;
            if (mon_ones > 9) begin
                mon_ones = 0;
                mon_tens = mon_tens + 1;
            end
            expected_mon = {mon_tens, mon_ones};
        end
    end else begin
        day_ones = day_ones + 1;
        if (day_ones > 9) begin
            day_ones = 0;
            day_tens = day_tens + 1;
        end
        expected_day = {day_tens, day_ones};
    end
endtask

// Test: REQ_DAY_INCREMENT
task test_day_increment();
    // [REQ_DAY_INCREMENT] normal_day_increment
    set_date(6'h15, 5'h1, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("normal_day_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] day_tens_increment
    set_date(6'h19, 5'h1, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("day_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_DAY_INCREMENT] last_day_reset
    set_date(6'h31, 5'h1, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("last_day_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_MONTH_INCREMENT
task test_month_increment();
    // [REQ_MONTH_INCREMENT] month_increment
    set_date(6'h28, 5'h2, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("month_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] month_tens_increment
    set_date(6'h30, 5'h9, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("month_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_MONTH_INCREMENT] year_end_reset
    set_date(6'h31, 5'hC, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_end_reset", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_YEAR_INCREMENT
task test_year_increment();
    // [REQ_YEAR_INCREMENT] year_ones_increment
    set_date(6'h31, 5'hC, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_ones_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_tens_increment
    set_date(6'h31, 5'hC, 14'h2019);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_tens_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_hundreds_increment
    set_date(6'h31, 5'hC, 14'h2099);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_hundreds_increment", expected_day, expected_mon, expected_year);
    
    // [REQ_YEAR_INCREMENT] year_thousands_increment
    set_date(6'h31, 5'hC, 14'h9999);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("year_thousands_increment", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_MONTH
task test_last_day_of_month();
    // [REQ_LAST_DAY_OF_MONTH] january_last_day
    set_date(6'h31, 5'h1, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("january_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_last_day
    set_date(6'h29, 5'h2, 14'h2024);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_leap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_nonleap_last_day
    set_date(6'h28, 5'h2, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_nonleap_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] april_last_day
    set_date(6'h30, 5'h4, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("april_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] december_last_day
    set_date(6'h31, 5'hC, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] invalid_month
    set_date(6'h15, 5'hD, 14'h2023);
    apply_ppd();
    // Month should be reset to 1, day should increment
    expected_day = 6'h16;
    expected_mon = 5'h1;
    wb_read();
    check_date("invalid_month", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] february_leap_not_last_day
    set_date(6'h28, 5'h2, 14'h2024);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("february_leap_not_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_MONTH] ordinary_non_last_day
    set_date(6'h15, 5'h6, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("ordinary_non_last_day", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LAST_DAY_OF_YEAR
task test_last_day_of_year();
    // [REQ_LAST_DAY_OF_YEAR] december_last_day
    set_date(6'h31, 5'hC, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("december_last_day", expected_day, expected_mon, expected_year);
    
    // [REQ_LAST_DAY_OF_YEAR] not_december
    set_date(6'h30, 5'hB, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("not_december", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_LEAP_YEAR_CALCULATION
task test_leap_year();
    // [REQ_LEAP_YEAR_CALCULATION] leap_year
    set_date(6'h28, 5'h2, 14'h2024);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_leap_year
    set_date(6'h28, 5'h2, 14'h2000);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("century_leap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] century_nonleap_year
    set_date(6'h28, 5'h2, 14'h1900);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("century_nonleap_year", expected_day, expected_mon, expected_year);
    
    // [REQ_LEAP_YEAR_CALCULATION] nonleap_year
    set_date(6'h28, 5'h2, 14'h2023);
    apply_ppd();
    increment_expected();
    wb_read();
    check_date("nonleap_year", expected_day, expected_mon, expected_year);
endtask

// Test: REQ_DAY_VALIDATION
task test_day_validation();
    // [REQ_DAY_VALIDATION] day_zero
    set_date(6'h0, 5'h1, 14'h2023);
    #1;
    wb_read();
    if (o_wb_data[5:0] !== 6'h1) $fatal(1, "[REQ_DAY_VALIDATION] day_zero: Day not reset to 1");
    
    // [REQ_DAY_VALIDATION] day_overflow
    set_date(6'h32, 5'h1, 14'h2023);
    #1;
    wb_read();
    if (o_wb_data[5:0] !== 6'h1) $fatal(1, "[REQ_DAY_VALIDATION] day_overflow: Day not reset to 1");
    
    // [REQ_DAY_VALIDATION] day_bcd_invalid
    set_date(6'h1A, 5'h1, 14'h2023); // 0x0A in ones digit
    #1;
    wb_read();
    if (o_wb_data[5:0] !== 6'h1) $fatal(1, "[REQ_DAY_VALIDATION] day_bcd_invalid: Day not reset to 1");
endtask

// Test: REQ_MONTH_VALIDATION
task test_month_validation();
    // [REQ_MONTH_VALIDATION] month_zero
    set_date(6'h1, 5'h0, 14'h2023);
    #1;
    wb_read();
    if (o_wb_data[12:8] !== 5'h1) $fatal(1, "[REQ_MONTH_VALIDATION] month_zero: Month not reset to 1");
    
    // [REQ_MONTH_VALIDATION] month_overflow
    set_date(6'h1, 5'hD, 14'h2023);
    #1;
    wb_read();
    if (o_wb_data[12:8] !== 5'h1) $fatal(1, "[REQ_MONTH_VALIDATION] month_overflow: Month not reset to 1");
    
    // [REQ_MONTH_VALIDATION] month_bcd_invalid
    set_date(6'h1, 5'hA, 14'h2023); // 0x0A in ones digit
    #1;
    wb_read();
    if (o_wb_data[12:8] !== 5'h1) $fatal(1, "[REQ_MONTH_VALIDATION] month_bcd_invalid: Month not reset to 1");
endtask

// Test: REQ_YEAR_BCD_VALIDATION
task test_year_validation();
    logic [13:0] invalid_year;
    
    // [REQ_YEAR_BCD_VALIDATION] year_ones_invalid
    invalid_year = 14'h202A; // ones digit = 0xA (10)
    set_date(6'h1, 5'h1, invalid_year);
    #1;
    wb_read();
    if (o_wb_data[3:0] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_ones_invalid: Ones digit not reset");
    
    // [REQ_YEAR_BCD_VALIDATION] year_tens_invalid
    invalid_year = 14'h20A3; // tens digit = 0xA (10)
    set_date(6'h1, 5'h1, invalid_year);
    #1;
    wb_read();
    if (o_wb_data[7:4] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_tens_invalid: Tens digit not reset");
    
    // [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid
    invalid_year = 14'h2A23; // hundreds digit = 0xA (10)
    set_date(6'h1, 5'h1, invalid_year);
    #1;
    wb_read();
    if (o_wb_data[11:8] !== 4'h0) $fatal(1, "[REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: Hundreds digit not reset");
endtask

// Test: REQ_WISHBONE_WRITE
task test_wishbone_write();
    // [REQ_WISHBONE_WRITE] write_day
    set_date(6'h15, 5'h3, 14'h2023);
    wb_write(32'h0000030F); // day=15, month=3, year=2023
    wb_read();
    check_date("write_day", 6'h15, 5'h3, 14'h2023);
    
    // [REQ_WISHBONE_WRITE] write_month
    set_date(6'h1, 5'h1, 14'h2023);
    wb_write(32'h00000601); // day=1, month=6, year=2023
    wb_read();
    check_date("write_month", 6'h1, 5'h6, 14'h2023);
    
    // [REQ_WISHBONE_WRITE] write_year
    set_date(6'h1, 5'h1, 14'h2023);
    wb_write(32'h07E50101); // day=1, month=1, year=2025
    wb_read();
    check_date("write_year", 6'h1, 5'h1, 14'h2025);
    
    // [REQ_WISHBONE_WRITE] write_day_disabled
    set_date(6'h10, 5'h2, 14'h2023);
    wb_write(32'h000002FF); // day=0xFF (disabled), month=2, year=2023
    wb_read();
    check_date("write_day_disabled", 6'h10, 5'h2, 14'h2023);
    
    // [REQ_WISHBONE_WRITE] write_month_disabled
    set_date(6'h10, 5'h2, 14'h2023);
    wb_write(32'h0000FF0A); // day=10, month=0xFF (disabled), year=2023
    wb_read();
    check_date("write_month_disabled", 6'h10, 5'h2, 14'h2023);
    
    // [REQ_WISHBONE_WRITE] write_year_disabled
    set_date(6'h10, 5'h2, 14'h2023);
    wb_write(32'hFFFF020A); // day=10, month=2, year=0xFFFF (disabled)
    wb_read();
    check_date("write_year_disabled", 6'h10, 5'h2, 14'h2023);
    
    // [REQ_WISHBONE_WRITE] write_all_disabled
    set_date(6'h10, 5'h2, 14'h2023);
    wb_write(32'hFFFFFFF); // all disabled
    wb_read();
    check_date("write_all_disabled", 6'h10, 5'h2, 14'h2023);
endtask

// Test: REQ_WISHBONE_READ
task test_wishbone_read();
    // [REQ_WISHBONE_READ] read_operation
    set_date(6'h25, 5'hC, 14'h2023);
    wb_read();
    check_date("read_operation", 6'h25, 5'hC, 14'h2023);
    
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
    if (o_wb_stall !== 0) $fatal(1, "[REQ_WISHBONE_READ] no_stall: Stall not deasserted");
endtask

// Main test sequence
initial begin
    init_signals();
    #10;
    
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
