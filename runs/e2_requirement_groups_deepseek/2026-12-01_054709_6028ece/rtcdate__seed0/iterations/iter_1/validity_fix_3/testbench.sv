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
    #5; // Extra settling time after write
endtask

// Task: Perform Wishbone read
task wb_read(output [31:0] data);
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (!o_wb_ack) $fatal(1, "[REQ_WISHBONE_READ] Read not acknowledged");
    data = o_wb_data;
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    #5; // Extra settling time after read
endtask

// Task: Set date via Wishbone
task set_date(input [5:0] day, input [4:0] month, input [13:0] year);
    logic [31:0] wdata;
    wdata = {2'h0, year, 3'h0, month, 2'h0, day};
    wb_write(wdata);
    #20; // Allow DUT to fully process the write
endtask

// Task: Check date
task check_date(input [5:0] exp_day, input [4:0] exp_month, input [13:0] exp_year, input string test_name);
    logic [31:0] rdata;
    logic [5:0] act_day;
    logic [4:0] act_mon;
    logic [13:0] act_year;
    
    wb_read(rdata);
    act_day = rdata[5:0];
    act_mon = rdata[12:8];
    act_year = rdata[29:16];
    
    if (act_day !== exp_day) begin
        $fatal(1, "[%s] Day mismatch: expected %0d, got %0d", test_name, exp_day, act_day);
    end
    if (act_mon !== exp_month) begin
        $fatal(1, "[%s] Month mismatch: expected %0d, got %0d", test_name, exp_month, act_mon);
    end
    if (act_year !== exp_year) begin
        $fatal(1, "[%s] Year mismatch: expected %0d, got %0d", test_name, exp_year, act_year);
    end
endtask

// Task: Apply PPD pulse
task apply_ppd();
    @(negedge i_clk);
    i_ppd = 1;
    @(posedge i_clk);
    #1;
    @(negedge i_clk);
    i_ppd = 0;
    #5; // Extra settling time after pulse
endtask

// Task: Check stall signal
task check_stall();
    if (o_wb_stall !== 0) $fatal(1, "[REQ_WISHBONE_READ] Stall should be 0");
endtask

// Test: Normal day increment
task test_normal_day_increment();
    set_date(6'h01, 5'h01, 14'h2024);
    apply_ppd();
    check_date(6'h02, 5'h01, 14'h2024, "REQ_DAY_INCREMENT normal_day_increment");
    $display("PASS: normal_day_increment");
endtask

// Test: Day tens increment
task test_day_tens_increment();
    set_date(6'h09, 5'h01, 14'h2024);
    apply_ppd();
    check_date(6'h10, 5'h01, 14'h2024, "REQ_DAY_INCREMENT day_tens_increment");
    $display("PASS: day_tens_increment");
endtask

// Test: Last day reset
task test_last_day_reset();
    set_date(6'h31, 5'h01, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h02, 14'h2024, "REQ_DAY_INCREMENT last_day_reset");
    $display("PASS: last_day_reset");
endtask

// Test: Month increment
task test_month_increment();
    set_date(6'h28, 5'h02, 14'h2023);
    apply_ppd();
    check_date(6'h01, 5'h03, 14'h2023, "REQ_MONTH_INCREMENT month_increment");
    $display("PASS: month_increment");
endtask

// Test: Month tens increment
task test_month_tens_increment();
    set_date(6'h30, 5'h09, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h10, 14'h2024, "REQ_MONTH_INCREMENT month_tens_increment");
    $display("PASS: month_tens_increment");
endtask

// Test: Year end reset
task test_year_end_reset();
    set_date(6'h31, 5'h12, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h2025, "REQ_MONTH_INCREMENT year_end_reset");
    $display("PASS: year_end_reset");
endtask

// Test: Year ones increment
task test_year_ones_increment();
    set_date(6'h31, 5'h12, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h2025, "REQ_YEAR_INCREMENT year_ones_increment");
    $display("PASS: year_ones_increment");
endtask

// Test: Year tens increment
task test_year_tens_increment();
    set_date(6'h31, 5'h12, 14'h2019);
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h2020, "REQ_YEAR_INCREMENT year_tens_increment");
    $display("PASS: year_tens_increment");
endtask

// Test: Year hundreds increment
task test_year_hundreds_increment();
    set_date(6'h31, 5'h12, 14'h1999);
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h2000, "REQ_YEAR_INCREMENT year_hundreds_increment");
    $display("PASS: year_hundreds_increment");
endtask

// Test: Year thousands increment (BCD 2999 -> 3000)
task test_year_thousands_increment();
    set_date(6'h31, 5'h12, 14'h2999);  // BCD 2999
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h3000, "REQ_YEAR_INCREMENT year_thousands_increment");
    $display("PASS: year_thousands_increment");
endtask

// Test: Year wrap-around (BCD 3999 -> 0000)
task test_year_wraparound();
    set_date(6'h31, 5'h12, 14'h3999);  // BCD 3999
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h0000, "REQ_YEAR_INCREMENT year_wraparound");
    $display("PASS: year_wraparound");
endtask

// Test: January last day
task test_january_last_day();
    set_date(6'h31, 5'h01, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h02, 14'h2024, "REQ_LAST_DAY_OF_MONTH january_last_day");
    $display("PASS: january_last_day");
endtask

// Test: February leap last day
task test_february_leap_last_day();
    set_date(6'h29, 5'h02, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h03, 14'h2024, "REQ_LAST_DAY_OF_MONTH february_leap_last_day");
    $display("PASS: february_leap_last_day");
endtask

// Test: February non-leap last day
task test_february_nonleap_last_day();
    set_date(6'h28, 5'h02, 14'h2023);
    apply_ppd();
    check_date(6'h01, 5'h03, 14'h2023, "REQ_LAST_DAY_OF_MONTH february_nonleap_last_day");
    $display("PASS: february_nonleap_last_day");
endtask

// Test: April last day
task test_april_last_day();
    set_date(6'h30, 5'h04, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h05, 14'h2024, "REQ_LAST_DAY_OF_MONTH april_last_day");
    $display("PASS: april_last_day");
endtask

// Test: December last day
task test_december_last_day();
    set_date(6'h31, 5'h12, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h01, 14'h2025, "REQ_LAST_DAY_OF_MONTH december_last_day");
    $display("PASS: december_last_day");
endtask

// Test: Invalid month
task test_invalid_month();
    set_date(6'h15, 5'h0F, 14'h2024);
    #20;
    check_date(6'h01, 5'h01, 14'h2024, "REQ_LAST_DAY_OF_MONTH invalid_month");
    $display("PASS: invalid_month");
endtask

// Test: February leap not last day
task test_february_leap_not_last_day();
    set_date(6'h28, 5'h02, 14'h2024);
    apply_ppd();
    check_date(6'h29, 5'h02, 14'h2024, "REQ_LAST_DAY_OF_MONTH february_leap_not_last_day");
    $display("PASS: february_leap_not_last_day");
endtask

// Test: Ordinary non-last day
task test_ordinary_non_last_day();
    set_date(6'h15, 5'h06, 14'h2024);
    apply_ppd();
    check_date(6'h16, 5'h06, 14'h2024, "REQ_LAST_DAY_OF_MONTH ordinary_non_last_day");
    $display("PASS: ordinary_non_last_day");
endtask

// Test: Not December
task test_not_december();
    set_date(6'h30, 5'h11, 14'h2024);
    apply_ppd();
    check_date(6'h01, 5'h12, 14'h2024, "REQ_LAST_DAY_OF_YEAR not_december");
    $display("PASS: not_december");
endtask

// Test: Leap year
task test_leap_year();
    set_date(6'h28, 5'h02, 14'h2024);
    apply_ppd();
    check_date(6'h29, 5'h02, 14'h2024, "REQ_LEAP_YEAR_CALCULATION leap_year");
    $display("PASS: leap_year");
endtask

// Test: Century leap year
task test_century_leap_year();
    set_date(6'h28, 5'h02, 14'h2000);
    apply_ppd();
    check_date(6'h29, 5'h02, 14'h2000, "REQ_LEAP_YEAR_CALCULATION century_leap_year");
    $display("PASS: century_leap_year");
endtask

// Test: Century non-leap year
task test_century_nonleap_year();
    set_date(6'h28, 5'h02, 14'h1900);
    apply_ppd();
    check_date(6'h01, 5'h03, 14'h1900, "REQ_LEAP_YEAR_CALCULATION century_nonleap_year");
    $display("PASS: century_nonleap_year");
endtask

// Test: Non-leap year
task test_nonleap_year();
    set_date(6'h28, 5'h02, 14'h2023);
    apply_ppd();
    check_date(6'h01, 5'h03, 14'h2023, "REQ_LEAP_YEAR_CALCULATION nonleap_year");
    $display("PASS: nonleap_year");
endtask

// Test: Day zero validation
task test_day_zero();
    set_date(6'h00, 5'h05, 14'h2024);
    #20;
    check_date(6'h01, 5'h05, 14'h2024, "REQ_DAY_VALIDATION day_zero");
    $display("PASS: day_zero");
endtask

// Test: Day overflow validation
task test_day_overflow();
    set_date(6'h20, 5'h05, 14'h2024);
    #20;
    check_date(6'h01, 5'h05, 14'h2024, "REQ_DAY_VALIDATION day_overflow");
    $display("PASS: day_overflow");
endtask

// Test: Day BCD invalid
task test_day_bcd_invalid();
    set_date(6'h0A, 5'h05, 14'h2024);
    #20;
    check_date(6'h01, 5'h05, 14'h2024, "REQ_DAY_VALIDATION day_bcd_invalid");
    $display("PASS: day_bcd_invalid");
endtask

// Test: Month zero validation
task test_month_zero();
    set_date(6'h15, 5'h00, 14'h2024);
    #20;
    check_date(6'h15, 5'h01, 14'h2024, "REQ_MONTH_VALIDATION month_zero");
    $display("PASS: month_zero");
endtask

// Test: Month overflow validation
task test_month_overflow();
    set_date(6'h15, 5'h0D, 14'h2024);
    #20;
    check_date(6'h15, 5'h01, 14'h2024, "REQ_MONTH_VALIDATION month_overflow");
    $display("PASS: month_overflow");
endtask

// Test: Month BCD invalid
task test_month_bcd_invalid();
    set_date(6'h15, 5'h0A, 14'h2024);
    #20;
    check_date(6'h15, 5'h01, 14'h2024, "REQ_MONTH_VALIDATION month_bcd_invalid");
    $display("PASS: month_bcd_invalid");
endtask

// Test: Year ones invalid
task test_year_ones_invalid();
    set_date(6'h15, 5'h05, 14'h202A);
    #20;
    check_date(6'h15, 5'h05, 14'h2020, "REQ_YEAR_BCD_VALIDATION year_ones_invalid");
    $display("PASS: year_ones_invalid");
endtask

// Test: Year tens invalid
task test_year_tens_invalid();
    set_date(6'h15, 5'h05, 14'h20A4);
    #20;
    check_date(6'h15, 5'h05, 14'h2004, "REQ_YEAR_BCD_VALIDATION year_tens_invalid");
    $display("PASS: year_tens_invalid");
endtask

// Test: Year hundreds invalid
task test_year_hundreds_invalid();
    set_date(6'h15, 5'h05, 14'h2A24);
    #20;
    check_date(6'h15, 5'h05, 14'h0024, "REQ_YEAR_BCD_VALIDATION year_hundreds_invalid");
    $display("PASS: year_hundreds_invalid");
endtask

// Test: Write day
task test_write_day();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'h00000515);
    check_date(6'h15, 5'h05, 14'h2024, "REQ_WISHBONE_WRITE write_day");
    $display("PASS: write_day");
endtask

// Test: Write month
task test_write_month();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'h00000A15);
    check_date(6'h15, 5'h0A, 14'h2024, "REQ_WISHBONE_WRITE write_month");
    $display("PASS: write_month");
endtask

// Test: Write year
task test_write_year();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'h20250515);
    check_date(6'h15, 5'h05, 14'h2025, "REQ_WISHBONE_WRITE write_year");
    $display("PASS: write_year");
endtask

// Test: Write day disabled
task test_write_day_disabled();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'h2025FF15);
    check_date(6'h15, 5'h05, 14'h2025, "REQ_WISHBONE_WRITE write_day_disabled");
    $display("PASS: write_day_disabled");
endtask

// Test: Write month disabled
task test_write_month_disabled();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'h2025FF15);
    check_date(6'h15, 5'h05, 14'h2025, "REQ_WISHBONE_WRITE write_month_disabled");
    $display("PASS: write_month_disabled");
endtask

// Test: Write year disabled
task test_write_year_disabled();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'hFFFF0515);
    check_date(6'h15, 5'h05, 14'h2024, "REQ_WISHBONE_WRITE write_year_disabled");
    $display("PASS: write_year_disabled");
endtask

// Test: Write all disabled
task test_write_all_disabled();
    set_date(6'h15, 5'h05, 14'h2024);
    wb_write(32'hFFFFFFFF);
    check_date(6'h15, 5'h05, 14'h2024, "REQ_WISHBONE_WRITE write_all_disabled");
    $display("PASS: write_all_disabled");
endtask

// Test: Read operation
task test_read_operation();
    logic [31:0] rdata;
    set_date(6'h15, 5'h05, 14'h2024);
    wb_read(rdata);
    if (rdata !== 32'h20240515) $fatal(1, "[REQ_WISHBONE_READ] read_operation data mismatch");
    $display("PASS: read_operation");
endtask

// Test: Ack asserted
task test_ack_asserted();
    @(negedge i_clk);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (!o_wb_ack) $fatal(1, "[REQ_WISHBONE_READ] ack_asserted failed");
    @(negedge i_clk);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    #5;
    $display("PASS: ack_asserted");
endtask

// Test: No stall
task test_no_stall();
    check_stall();
    $display("PASS: no_stall");
endtask

// Main test sequence
initial begin
    init_signals();
    #20;
    
    // REQ_DAY_INCREMENT tests
    test_normal_day_increment();
    test_day_tens_increment();
    test_last_day_reset();
    
    // REQ_MONTH_INCREMENT tests
    test_month_increment();
    test_month_tens_increment();
    test_year_end_reset();
    
    // REQ_YEAR_INCREMENT tests
    test_year_ones_increment();
    test_year_tens_increment();
    test_year_hundreds_increment();
    test_year_thousands_increment();
    test_year_wraparound();
    
    // REQ_LAST_DAY_OF_MONTH tests
    test_january_last_day();
    test_february_leap_last_day();
    test_february_nonleap_last_day();
    test_april_last_day();
    test_december_last_day();
    test_invalid_month();
    test_february_leap_not_last_day();
    test_ordinary_non_last_day();
    
    // REQ_LAST_DAY_OF_YEAR tests
    test_december_last_day();
    test_not_december();
    
    // REQ_LEAP_YEAR_CALCULATION tests
    test_leap_year();
    test_century_leap_year();
    test_century_nonleap_year();
    test_nonleap_year();
    
    // REQ_DAY_VALIDATION tests
    test_day_zero();
    test_day_overflow();
    test_day_bcd_invalid();
    
    // REQ_MONTH_VALIDATION tests
    test_month_zero();
    test_month_overflow();
    test_month_bcd_invalid();
    
    // REQ_YEAR_BCD_VALIDATION tests
    test_year_ones_invalid();
    test_year_tens_invalid();
    test_year_hundreds_invalid();
    
    // REQ_WISHBONE_WRITE tests
    test_write_day();
    test_write_month();
    test_write_year();
    test_write_day_disabled();
    test_write_month_disabled();
    test_write_year_disabled();
    test_write_all_disabled();
    
    // REQ_WISHBONE_READ tests
    test_read_operation();
    test_ack_asserted();
    test_no_stall();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
