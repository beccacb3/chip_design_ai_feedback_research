`timescale 1ns/1ps

module tb_rtcdate;

// DUT interface
logic i_clk;
logic i_ppd;
logic i_wb_cyc, i_wb_stb, i_wb_we;
logic [31:0] i_wb_data;
logic o_wb_ack;
logic o_wb_stall;
logic [31:0] o_wb_data;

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

// Testbench variables
logic [5:0] exp_day;
logic [4:0] exp_mon;
logic [13:0] exp_year;
logic [31:0] exp_wb_data;

// Function: Convert decimal to BCD (14-bit)
function [13:0] dec_to_bcd14(input [13:0] value);
    logic [3:0] thousands, hundreds, tens, ones;
    begin
        thousands = value / 1000;
        hundreds = (value % 1000) / 100;
        tens = (value % 100) / 10;
        ones = value % 10;
        dec_to_bcd14 = {thousands, hundreds, tens, ones};
    end
endfunction

// Function: Convert BCD to decimal
function [13:0] bcd14_to_dec(input [13:0] bcd);
    logic [3:0] thousands, hundreds, tens, ones;
    begin
        thousands = bcd[13:12];
        hundreds = bcd[11:8];
        tens = bcd[7:4];
        ones = bcd[3:0];
        bcd14_to_dec = thousands * 1000 + hundreds * 100 + tens * 10 + ones;
    end
endfunction

// Function: Convert decimal day to BCD (6-bit)
function [5:0] dec_to_bcd6(input [5:0] value);
    logic [3:0] tens, ones;
    begin
        tens = value / 10;
        ones = value % 10;
        dec_to_bcd6 = {tens, ones};
    end
endfunction

// Function: Convert decimal month to BCD (5-bit)
function [4:0] dec_to_bcd5(input [4:0] value);
    logic [3:0] tens, ones;
    begin
        tens = value / 10;
        ones = value % 10;
        dec_to_bcd5 = {tens, ones};
    end
endfunction

// Task: Initialize DUT
task init_dut();
    i_ppd = 0;
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 32'h0;
    exp_day = dec_to_bcd6(6'd1);
    exp_mon = dec_to_bcd5(5'd1);
    exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
endtask

// Task: Wishbone write - signals set before clock edge
task wb_write(input [31:0] data);
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 1;
    i_wb_data = data;
    @(posedge i_clk);
    #1;
    if (o_wb_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Write ack not asserted");
    i_wb_cyc = 0;
    i_wb_stb = 0;
    i_wb_we = 0;
    i_wb_data = 32'h0;
    @(posedge i_clk);
    #1;
endtask

// Task: Wishbone read - signals set before clock edge
task wb_read();
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (o_wb_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted");
    exp_wb_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
    if (o_wb_data !== exp_wb_data) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Expected %h, got %h", exp_wb_data, o_wb_data);
    i_wb_cyc = 0;
    i_wb_stb = 0;
    @(posedge i_clk);
    #1;
endtask

// Task: Apply PPD pulse - set before clock edge
task ppd_pulse();
    i_ppd = 1;
    @(posedge i_clk);
    #1;
    i_ppd = 0;
    @(posedge i_clk);
    #1;
endtask

// Task: Check current date
task check_date();
    logic [31:0] read_data;
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    read_data = o_wb_data;
    i_wb_cyc = 0;
    i_wb_stb = 0;
    exp_wb_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
    if (read_data !== exp_wb_data) $fatal(1, "FAIL: Date mismatch. Expected day=%0d mon=%0d year=%0d, got day=%0d mon=%0d year=%0d", 
        bcd6_to_dec(exp_day), bcd5_to_dec(exp_mon), bcd14_to_dec(exp_year), 
        bcd6_to_dec(read_data[5:0]), bcd5_to_dec(read_data[12:8]), bcd14_to_dec(read_data[29:16]));
    @(posedge i_clk);
    #1;
endtask

// Function: Convert BCD (6-bit) to decimal
function [5:0] bcd6_to_dec(input [5:0] bcd);
    logic [3:0] tens, ones;
    begin
        tens = bcd[5:4];
        ones = bcd[3:0];
        bcd6_to_dec = tens * 10 + ones;
    end
endfunction

// Function: Convert BCD (5-bit) to decimal
function [4:0] bcd5_to_dec(input [4:0] bcd);
    logic [3:0] tens, ones;
    begin
        tens = bcd[4];
        ones = bcd[3:0];
        bcd5_to_dec = tens * 10 + ones;
    end
endfunction

// Task: Increment expected date (BCD-aware)
task inc_exp_date();
    logic [3:0] day_ones, day_tens;
    logic [3:0] mon_ones, mon_tens;
    logic [3:0] year_ones, year_tens, year_hundreds, year_thousands;
    logic is_leap;
    logic [4:0] last_day;
    logic [13:0] year_dec;
    
    // Extract BCD digits
    day_ones = exp_day[3:0];
    day_tens = exp_day[5:4];
    mon_ones = exp_mon[3:0];
    mon_tens = exp_mon[4];
    year_ones = exp_year[3:0];
    year_tens = exp_year[7:4];
    year_hundreds = exp_year[11:8];
    year_thousands = exp_year[13:12];
    
    // Convert year to decimal for leap year check
    year_dec = bcd14_to_dec(exp_year);
    
    // Check leap year
    is_leap = ((year_dec % 4 == 0) && (year_dec % 100 != 0)) || (year_dec % 400 == 0);
    
    // Determine last day of month
    case (bcd5_to_dec(exp_mon))
        5'd1, 5'd3, 5'd5, 5'd7, 5'd8, 5'd10, 5'd12: last_day = 5'd31;
        5'd4, 5'd6, 5'd9, 5'd11: last_day = 5'd30;
        5'd2: last_day = is_leap ? 5'd29 : 5'd28;
        default: last_day = 5'd31;
    endcase
    
    // Increment day
    if (bcd6_to_dec(exp_day) == last_day) begin
        exp_day = dec_to_bcd6(6'd1);
        // Increment month
        if (bcd5_to_dec(exp_mon) == 5'd12) begin
            exp_mon = dec_to_bcd5(5'd1);
            // Increment year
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
            exp_year = {year_thousands, year_hundreds, year_tens, year_ones};
        end else begin
            // Increment month with BCD carry
            mon_ones = mon_ones + 1;
            if (mon_ones > 9) begin
                mon_ones = 0;
                mon_tens = mon_tens + 1;
            end
            exp_mon = {mon_tens, mon_ones};
        end
    end else begin
        // Increment day with BCD carry
        day_ones = day_ones + 1;
        if (day_ones > 9) begin
            day_ones = 0;
            day_tens = day_tens + 1;
        end
        exp_day = {day_tens, day_ones};
    end
endtask

// Test: REQ_DAY_INCREMENT
task test_day_increment();
    $display("Testing [REQ_DAY_INCREMENT]...");
    init_dut();
    
    // Normal day increment (Jan 1 -> Jan 2)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Day tens increment (Jan 9 -> Jan 10)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd9)});
    exp_day = dec_to_bcd6(6'd9); exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Last day reset (Jan 31 -> Feb 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_MONTH_INCREMENT
task test_month_increment();
    $display("Testing [REQ_MONTH_INCREMENT]...");
    init_dut();
    
    // Month increment (Apr 30 -> May 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd4), 2'd0, dec_to_bcd6(6'd30)});
    exp_day = dec_to_bcd6(6'd30); exp_mon = dec_to_bcd5(5'd4); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Month tens increment (Sep 30 -> Oct 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd9), 2'd0, dec_to_bcd6(6'd30)});
    exp_day = dec_to_bcd6(6'd30); exp_mon = dec_to_bcd5(5'd9); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Year end reset (Dec 31 -> Jan 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_YEAR_INCREMENT
task test_year_increment();
    $display("Testing [REQ_YEAR_INCREMENT]...");
    init_dut();
    
    // Year ones increment (1999 -> 2000)
    wb_write({dec_to_bcd14(14'd1999), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd1999);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Year tens increment (2009 -> 2010)
    wb_write({dec_to_bcd14(14'd2009), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd2009);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Year hundreds increment (2099 -> 2100)
    wb_write({dec_to_bcd14(14'd2099), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd2099);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Year thousands increment (9999 -> 0000)
    wb_write({dec_to_bcd14(14'd9999), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd9999);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_LAST_DAY_OF_MONTH
task test_last_day_of_month();
    $display("Testing [REQ_LAST_DAY_OF_MONTH]...");
    init_dut();
    
    // January 31 -> Feb 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // February leap year (2000 is leap, Feb 29 -> Mar 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd29)});
    exp_day = dec_to_bcd6(6'd29); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // February non-leap year (2001, Feb 28 -> Mar 1)
    wb_write({dec_to_bcd14(14'd2001), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd28)});
    exp_day = dec_to_bcd6(6'd28); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2001);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // April 30 -> May 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd4), 2'd0, dec_to_bcd6(6'd30)});
    exp_day = dec_to_bcd6(6'd30); exp_mon = dec_to_bcd5(5'd4); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // December 31 -> Jan 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // February leap not last day (Feb 28 in leap year -> Feb 29)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd28)});
    exp_day = dec_to_bcd6(6'd28); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Ordinary non-last day (Mar 15 -> Mar 16)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd3), 2'd0, dec_to_bcd6(6'd15)});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd3); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_LAST_DAY_OF_YEAR
task test_last_day_of_year();
    $display("Testing [REQ_LAST_DAY_OF_YEAR]...");
    init_dut();
    
    // December 31 -> Jan 1 next year
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd12), 2'd0, dec_to_bcd6(6'd31)});
    exp_day = dec_to_bcd6(6'd31); exp_mon = dec_to_bcd5(5'd12); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Not December (Nov 30 -> Dec 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd11), 2'd0, dec_to_bcd6(6'd30)});
    exp_day = dec_to_bcd6(6'd30); exp_mon = dec_to_bcd5(5'd11); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_LEAP_YEAR_CALCULATION
task test_leap_year();
    $display("Testing [REQ_LEAP_YEAR_CALCULATION]...");
    init_dut();
    
    // Leap year (2000, Feb 28 -> Feb 29)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd28)});
    exp_day = dec_to_bcd6(6'd28); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Century leap year (2000, Feb 29 -> Mar 1)
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd29)});
    exp_day = dec_to_bcd6(6'd29); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2000);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Century non-leap year (1900, Feb 28 -> Mar 1)
    wb_write({dec_to_bcd14(14'd1900), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd28)});
    exp_day = dec_to_bcd6(6'd28); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd1900);
    ppd_pulse();
    inc_exp_date();
    check_date();
    
    // Non-leap year (2001, Feb 28 -> Mar 1)
    wb_write({dec_to_bcd14(14'd2001), 3'd0, dec_to_bcd5(5'd2), 2'd0, dec_to_bcd6(6'd28)});
    exp_day = dec_to_bcd6(6'd28); exp_mon = dec_to_bcd5(5'd2); exp_year = dec_to_bcd14(14'd2001);
    ppd_pulse();
    inc_exp_date();
    check_date();
endtask

// Test: REQ_DAY_VALIDATION
task test_day_validation();
    $display("Testing [REQ_DAY_VALIDATION]...");
    init_dut();
    
    // Day zero -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, 6'd0});
    exp_day = 6'd0; exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_day = dec_to_bcd6(6'd1);
    check_date();
    
    // Day overflow (>31) -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, 6'd32});
    exp_day = 6'd32; exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_day = dec_to_bcd6(6'd1);
    check_date();
    
    // Day BCD invalid (ones digit > 9) -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, 6'h0A});
    exp_day = 6'h0A; exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_day = dec_to_bcd6(6'd1);
    check_date();
endtask

// Test: REQ_MONTH_VALIDATION
task test_month_validation();
    $display("Testing [REQ_MONTH_VALIDATION]...");
    init_dut();
    
    // Month zero -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, 5'd0, 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = 5'd0; exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_mon = dec_to_bcd5(5'd1);
    check_date();
    
    // Month overflow (>12) -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, 5'd13, 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = 5'd13; exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_mon = dec_to_bcd5(5'd1);
    check_date();
    
    // Month BCD invalid (ones digit > 9) -> reset to 1
    wb_write({dec_to_bcd14(14'd2000), 3'd0, 5'h0A, 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = 5'h0A; exp_year = dec_to_bcd14(14'd2000);
    @(posedge i_clk);
    #1;
    exp_mon = dec_to_bcd5(5'd1);
    check_date();
endtask

// Test: REQ_YEAR_BCD_VALIDATION
task test_year_validation();
    $display("Testing [REQ_YEAR_BCD_VALIDATION]...");
    init_dut();
    
    // Year ones invalid -> reset ones to 0
    wb_write({14'h200A, 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = dec_to_bcd5(5'd1); exp_year = 14'h200A;
    @(posedge i_clk);
    #1;
    exp_year = 14'h2000;
    check_date();
    
    // Year tens invalid -> reset tens to 0
    wb_write({14'h20A0, 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = dec_to_bcd5(5'd1); exp_year = 14'h20A0;
    @(posedge i_clk);
    #1;
    exp_year = 14'h2000;
    check_date();
    
    // Year hundreds invalid -> reset hundreds to 0
    wb_write({14'hA000, 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd1)});
    exp_day = dec_to_bcd6(6'd1); exp_mon = dec_to_bcd5(5'd1); exp_year = 14'hA000;
    @(posedge i_clk);
    #1;
    exp_year = 14'h0000;
    check_date();
endtask

// Test: REQ_WISHBONE_WRITE
task test_wishbone_write();
    $display("Testing [REQ_WISHBONE_WRITE]...");
    init_dut();
    
    // Write day
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd1), 2'd0, dec_to_bcd6(6'd15)});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd1); exp_year = dec_to_bcd14(14'd2000);
    check_date();
    
    // Write month
    wb_write({dec_to_bcd14(14'd2000), 3'd0, dec_to_bcd5(5'd6), 2'd0, dec_to_bcd6(6'd15)});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd6); exp_year = dec_to_bcd14(14'd2000);
    check_date();
    
    // Write year
    wb_write({dec_to_bcd14(14'd2020), 3'd0, dec_to_bcd5(5'd6), 2'd0, dec_to_bcd6(6'd15)});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd6); exp_year = dec_to_bcd14(14'd2020);
    check_date();
    
    // Write day disabled (0xFF in day field)
    wb_write({dec_to_bcd14(14'd2020), 3'd0, dec_to_bcd5(5'd6), 2'd0, 6'h3F});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd6); exp_year = dec_to_bcd14(14'd2020);
    check_date();
    
    // Write month disabled (0xFF in month field)
    wb_write({dec_to_bcd14(14'd2020), 3'd0, 5'h1F, 2'd0, dec_to_bcd6(6'd20)});
    exp_day = dec_to_bcd6(6'd20); exp_mon = dec_to_bcd5(5'd6); exp_year = dec_to_bcd14(14'd2020);
    check_date();
    
    // Write year disabled (0xFFFF in year field)
    wb_write({14'h3FFF, 3'd0, dec_to_bcd5(5'd7), 2'd0, dec_to_bcd6(6'd21)});
    exp_day = dec_to_bcd6(6'd21); exp_mon = dec_to_bcd5(5'd7); exp_year = dec_to_bcd14(14'd2020);
    check_date();
    
    // Write all disabled
    wb_write({14'h3FFF, 3'd0, 5'h1F, 2'd0, 6'h3F});
    exp_day = dec_to_bcd6(6'd21); exp_mon = dec_to_bcd5(5'd7); exp_year = dec_to_bcd14(14'd2020);
    check_date();
endtask

// Test: REQ_WISHBONE_READ
task test_wishbone_read();
    $display("Testing [REQ_WISHBONE_READ]...");
    init_dut();
    
    // Read operation
    wb_write({dec_to_bcd14(14'd2024), 3'd0, dec_to_bcd5(5'd3), 2'd0, dec_to_bcd6(6'd15)});
    exp_day = dec_to_bcd6(6'd15); exp_mon = dec_to_bcd5(5'd3); exp_year = dec_to_bcd14(14'd2024);
    wb_read();
    
    // Ack asserted
    i_wb_cyc = 1;
    i_wb_stb = 1;
    i_wb_we = 0;
    @(posedge i_clk);
    #1;
    if (o_wb_ack !== 1'b1) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack not asserted");
    i_wb_cyc = 0;
    i_wb_stb = 0;
    @(posedge i_clk);
    #1;
    
    // No stall
    if (o_wb_stall !== 1'b0) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall should be 0");
endtask

// Main test sequence
initial begin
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

endmodule
