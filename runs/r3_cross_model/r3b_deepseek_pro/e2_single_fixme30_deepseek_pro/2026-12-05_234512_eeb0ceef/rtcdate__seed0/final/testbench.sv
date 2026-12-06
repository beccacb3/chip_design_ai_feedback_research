`timescale 1ns/1ps

module tb_rtcdate;
    // DUT signals
    reg         i_clk;
    reg         i_ppd;
    reg         i_wb_cyc;
    reg         i_wb_stb;
    reg         i_wb_we;
    reg  [31:0] i_wb_data;
    wire        o_wb_ack;
    wire        o_wb_stall;
    wire [31:0] o_wb_data;

    // DUT instantiation
    rtcdate dut (
        .i_clk      (i_clk),
        .i_ppd      (i_ppd),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data)
    );

    // Expected state tracking
    reg [5:0]  exp_day;
    reg [4:0]  exp_mon;
    reg [13:0] exp_year;

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Helper: convert a single BCD digit (4-bit) to binary
    function automatic [3:0] bcd_to_bin(input [3:0] bcd);
        if (bcd > 9)
            bcd_to_bin = 4'd0;
        else
            bcd_to_bin = bcd;
    endfunction

    // Helper: convert 8-bit BCD (two digits) to binary
    function automatic [7:0] bcd8_to_bin(input [7:0] bcd);
        reg [7:0] ones_val;
        reg [7:0] tens_val;
        ones_val = {4'd0, bcd_to_bin(bcd[3:0])};
        tens_val = {4'd0, bcd_to_bin(bcd[7:4])};
        bcd8_to_bin = ones_val + 10 * tens_val;
    endfunction

    // Helper: convert 16-bit BCD (four digits) to binary
    function automatic [15:0] bcd16_to_bin(input [15:0] bcd);
        reg [15:0] ones_val;
        reg [15:0] tens_val;
        reg [15:0] hundreds_val;
        reg [15:0] thousands_val;
        ones_val      = {12'd0, bcd_to_bin(bcd[3:0])};
        tens_val      = {12'd0, bcd_to_bin(bcd[7:4])};
        hundreds_val  = {12'd0, bcd_to_bin(bcd[11:8])};
        thousands_val = {12'd0, bcd_to_bin(bcd[15:12])};
        bcd16_to_bin = ones_val + 10 * tens_val + 100 * hundreds_val + 1000 * thousands_val;
    endfunction

    // Helper: convert binary (0-9) to single BCD digit
    function automatic [3:0] bin_to_bcd(input [3:0] bin);
        bin_to_bcd = bin % 10;
    endfunction

    // Helper: convert binary (0-99) to 8-bit BCD
    function automatic [7:0] bin_to_bcd8(input [7:0] bin);
        reg [7:0] tens;
        reg [7:0] ones;
        reg [3:0] tens_nibble;
        reg [3:0] ones_nibble;
        tens = bin / 10;
        ones = bin % 10;
        tens_nibble = bin_to_bcd(tens[3:0]);
        ones_nibble = bin_to_bcd(ones[3:0]);
        bin_to_bcd8 = {tens_nibble, ones_nibble};
    endfunction

    // Helper: convert binary (0-9999) to 16-bit BCD
    function automatic [15:0] bin_to_bcd16(input [15:0] bin);
        reg [15:0] thousands;
        reg [15:0] hundreds;
        reg [15:0] tens;
        reg [15:0] ones;
        reg [3:0]  bcd_thousands;
        reg [3:0]  bcd_hundreds;
        reg [3:0]  bcd_tens;
        reg [3:0]  bcd_ones;
        thousands = bin / 1000;
        hundreds  = (bin / 100) % 10;
        tens      = (bin / 10) % 10;
        ones      = bin % 10;
        bcd_thousands = bin_to_bcd(thousands[3:0]);
        bcd_hundreds  = bin_to_bcd(hundreds[3:0]);
        bcd_tens      = bin_to_bcd(tens[3:0]);
        bcd_ones      = bin_to_bcd(ones[3:0]);
        bin_to_bcd16 = {bcd_thousands, bcd_hundreds, bcd_tens, bcd_ones};
    endfunction

    // Leap year check (binary year)
    function automatic is_leap(input [15:0] year_bin);
        if ((year_bin % 4 == 0) && ((year_bin % 100 != 0) || (year_bin % 400 == 0)))
            is_leap = 1;
        else
            is_leap = 0;
    endfunction

    // Last day of month (binary month, binary year)
    function automatic [5:0] last_day_of_month(input [4:0] mon_bin, input [15:0] year_bin);
        case (mon_bin)
            1, 3, 5, 7, 8, 10, 12: last_day_of_month = 31;
            4, 6, 9, 11:            last_day_of_month = 30;
            2:                      last_day_of_month = is_leap(year_bin) ? 29 : 28;
            default:                last_day_of_month = 0;
        endcase
    endfunction

    // Update expected state after a day pulse
    task automatic update_expected_day;
        reg [7:0]  day_bin;
        reg [7:0]  mon_bin;
        reg [15:0] year_bin;
        reg [5:0]  last_day;
        begin
            day_bin  = bcd8_to_bin({2'b00, exp_day});
            mon_bin  = bcd8_to_bin({3'b000, exp_mon});
            year_bin = bcd16_to_bin({2'b00, exp_year});
            last_day = last_day_of_month(mon_bin[4:0], year_bin);

            if (day_bin >= last_day) begin
                // Last day of month
                day_bin = 1;
                if (mon_bin == 12) begin
                    mon_bin = 1;
                    year_bin = year_bin + 1;
                end else begin
                    mon_bin = mon_bin + 1;
                end
            end else begin
                day_bin = day_bin + 1;
            end

            exp_day  = bin_to_bcd8(day_bin[7:0])[5:0];
            exp_mon  = bin_to_bcd8(mon_bin[7:0])[4:0];
            exp_year = bin_to_bcd16(year_bin)[13:0];
        end
    endtask

    // Apply a day pulse
    task automatic pulse_day;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            update_expected_day;
        end
    endtask

    // Wishbone write operation
    task automatic wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Check ack
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "[REQ_WISHBONE_WRITE] FAIL: o_wb_ack not asserted during write");
            end
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Wishbone read operation
    task automatic wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
            // Check ack
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "[REQ_WISHBONE_READ] FAIL: o_wb_ack not asserted during read");
            end
            data = o_wb_data;
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Check current DUT state against expected
    task automatic check_state;
        reg [31:0] read_data;
        reg [31:0] expected_data;
        begin
            wb_read(read_data);
            expected_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: State mismatch. Expected %h, got %h", expected_data, read_data);
            end
        end
    endtask

    // Check stall is always 0
    task automatic check_stall;
        begin
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "[REQ_WISHBONE_READ] FAIL: o_wb_stall is not 0");
            end
        end
    endtask

    // Initialize
    task automatic init;
        begin
            i_clk     = 1'b0;
            i_ppd     = 1'b0;
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            i_wb_data = 32'h0;
            exp_day   = 6'h01;
            exp_mon   = 5'h01;
            exp_year  = 14'h2000;
            repeat(5) @(posedge i_clk);
        end
    endtask

    // =============================================
    // Test procedures
    // =============================================

    // [REQ_DAY_INCREMENT] Normal day increment
    task automatic test_day_increment;
        begin
            // Set to Jan 1, 2000
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;

            // Pulse day -> Jan 2
            pulse_day;
            if (exp_day !== 6'h02) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day did not increment to 2");
            check_state;

            // Pulse several days to Jan 9
            for (int i = 0; i < 7; i++) pulse_day;
            if (exp_day !== 6'h09) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day did not reach 9");
            check_state;
        end
    endtask

    // [REQ_DAY_INCREMENT] Day tens increment (9 -> 10)
    task automatic test_day_tens_increment;
        begin
            // Set to Jan 9, 2000
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h09});
            exp_day  = 6'h09;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;

            // Pulse -> Jan 10
            pulse_day;
            if (exp_day !== 6'h10) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day tens did not increment (9->10)");
            check_state;

            // Pulse to Jan 19
            for (int i = 0; i < 9; i++) pulse_day;
            if (exp_day !== 6'h19) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day did not reach 19");
            check_state;

            // Pulse -> Jan 20
            pulse_day;
            if (exp_day !== 6'h20) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day tens did not increment (19->20)");
            check_state;

            // Pulse to Jan 29
            for (int i = 0; i < 9; i++) pulse_day;
            if (exp_day !== 6'h29) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day did not reach 29");
            check_state;

            // Pulse -> Jan 30
            pulse_day;
            if (exp_day !== 6'h30) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day tens did not increment (29->30)");
            check_state;

            // Pulse -> Jan 31
            pulse_day;
            if (exp_day !== 6'h31) $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Day did not reach 31");
            check_state;
        end
    endtask

    // [REQ_DAY_INCREMENT] Last day reset
    task automatic test_last_day_reset;
        begin
            // Jan 31 -> Feb 1
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h02)
                $fatal(1, "[REQ_DAY_INCREMENT] FAIL: Last day of Jan did not reset to Feb 1");
            check_state;
        end
    endtask

    // [REQ_MONTH_INCREMENT] Month increment
    task automatic test_month_increment;
        begin
            // Feb 28, 2001 (non-leap) -> Mar 1
            wb_write({2'h0, 14'h2001, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2001;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h03)
                $fatal(1, "[REQ_MONTH_INCREMENT] FAIL: Month did not increment from Feb to Mar");
            check_state;

            // Apr 30 -> May 1
            wb_write({2'h0, 14'h2001, 3'h0, 5'h04, 2'h0, 6'h30});
            exp_day  = 6'h30;
            exp_mon  = 5'h04;
            exp_year = 14'h2001;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h05)
                $fatal(1, "[REQ_MONTH_INCREMENT] FAIL: Month did not increment from Apr to May");
            check_state;
        end
    endtask

    // [REQ_MONTH_INCREMENT] Month tens increment (Sep->Oct)
    task automatic test_month_tens_increment;
        begin
            // Sep 30 -> Oct 1
            wb_write({2'h0, 14'h2001, 3'h0, 5'h09, 2'h0, 6'h30});
            exp_day  = 6'h30;
            exp_mon  = 5'h09;
            exp_year = 14'h2001;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h10)
                $fatal(1, "[REQ_MONTH_INCREMENT] FAIL: Month tens did not increment (Sep->Oct)");
            check_state;
        end
    endtask

    // [REQ_MONTH_INCREMENT] Year end reset
    task automatic test_year_end_reset;
        begin
            // Dec 31, 2000 -> Jan 1, 2001
            wb_write({2'h0, 14'h2000, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h01 || exp_year !== 14'h2001)
                $fatal(1, "[REQ_MONTH_INCREMENT] FAIL: Year end did not reset month to Jan and increment year");
            check_state;
        end
    endtask

    // [REQ_YEAR_INCREMENT] Year ones increment
    task automatic test_year_ones_increment;
        begin
            // Dec 31, 2000 -> Jan 1, 2001
            wb_write({2'h0, 14'h2000, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_year !== 14'h2001)
                $fatal(1, "[REQ_YEAR_INCREMENT] FAIL: Year ones did not increment");
            check_state;
        end
    endtask

    // [REQ_YEAR_INCREMENT] Year tens increment
    task automatic test_year_tens_increment;
        begin
            // Set to Dec 31, 2009
            wb_write({2'h0, 14'h2009, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2009;
            check_state;
            pulse_day;
            if (exp_year !== 14'h2010)
                $fatal(1, "[REQ_YEAR_INCREMENT] FAIL: Year tens did not increment");
            check_state;
        end
    endtask

    // [REQ_YEAR_INCREMENT] Year hundreds increment
    task automatic test_year_hundreds_increment;
        begin
            // Set to Dec 31, 2099
            wb_write({2'h0, 14'h2099, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2099;
            check_state;
            pulse_day;
            if (exp_year !== 14'h2100)
                $fatal(1, "[REQ_YEAR_INCREMENT] FAIL: Year hundreds did not increment");
            check_state;
        end
    endtask

    // [REQ_YEAR_INCREMENT] Year thousands increment
    task automatic test_year_thousands_increment;
        begin
            // Set to Dec 31, 2999
            wb_write({2'h0, 14'h2999, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2999;
            check_state;
            pulse_day;
            if (exp_year !== 14'h3000)
                $fatal(1, "[REQ_YEAR_INCREMENT] FAIL: Year thousands did not increment");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] January last day
    task automatic test_january_last_day;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h02)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: January last day not handled");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] February leap year last day
    task automatic test_february_leap_last_day;
        begin
            // Feb 29, 2000 (leap year)
            wb_write({2'h0, 14'h2000, 3'h0, 5'h02, 2'h0, 6'h29});
            exp_day  = 6'h29;
            exp_mon  = 5'h02;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h03)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: Feb 29 leap year not handled");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] February non-leap last day
    task automatic test_february_nonleap_last_day;
        begin
            // Feb 28, 2001 (non-leap)
            wb_write({2'h0, 14'h2001, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2001;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h03)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: Feb 28 non-leap not handled");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] April last day
    task automatic test_april_last_day;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h04, 2'h0, 6'h30});
            exp_day  = 6'h30;
            exp_mon  = 5'h04;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h05)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: April last day not handled");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] December last day
    task automatic test_december_last_day;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h01 || exp_year !== 14'h2001)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: December last day not handled");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] Invalid month
    task automatic test_invalid_month;
        begin
            // Write invalid month 13, day 1
            wb_write({2'h0, 14'h2000, 3'h0, 5'h13, 2'h0, 6'h01});
            // Month validation should reset to 1
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
            // Pulse day, should increment normally from Jan 1
            pulse_day;
            if (exp_day !== 6'h02)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: Invalid month not corrected");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] February leap not last day
    task automatic test_february_leap_not_last_day;
        begin
            // Feb 28, 2000 (leap year) -> Feb 29
            wb_write({2'h0, 14'h2000, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h29 || exp_mon !== 5'h02)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: Feb 28 leap year did not go to 29");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_MONTH] Ordinary non-last day
    task automatic test_ordinary_non_last_day;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h03, 2'h0, 6'h15});
            exp_day  = 6'h15;
            exp_mon  = 5'h03;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h16)
                $fatal(1, "[REQ_LAST_DAY_OF_MONTH] FAIL: Ordinary day did not increment");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_YEAR] December last day
    task automatic test_december_last_day_year;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_year !== 14'h2001)
                $fatal(1, "[REQ_LAST_DAY_OF_YEAR] FAIL: Year did not increment on Dec 31");
            check_state;
        end
    endtask

    // [REQ_LAST_DAY_OF_YEAR] Not December
    task automatic test_not_december;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h11, 2'h0, 6'h30});
            exp_day  = 6'h30;
            exp_mon  = 5'h11;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_year !== 14'h2000)
                $fatal(1, "[REQ_LAST_DAY_OF_YEAR] FAIL: Year incremented on non-December month");
            check_state;
        end
    endtask

    // [REQ_LEAP_YEAR_CALCULATION] Leap year
    task automatic test_leap_year;
        begin
            // 2004 is leap year (divisible by 4, not century)
            wb_write({2'h0, 14'h2004, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2004;
            check_state;
            pulse_day;
            if (exp_day !== 6'h29)
                $fatal(1, "[REQ_LEAP_YEAR_CALCULATION] FAIL: 2004 not treated as leap year");
            check_state;
        end
    endtask

    // [REQ_LEAP_YEAR_CALCULATION] Century leap year
    task automatic test_century_leap_year;
        begin
            // 2000 is leap year (divisible by 400)
            wb_write({2'h0, 14'h2000, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2000;
            check_state;
            pulse_day;
            if (exp_day !== 6'h29)
                $fatal(1, "[REQ_LEAP_YEAR_CALCULATION] FAIL: 2000 not treated as leap year");
            check_state;
        end
    endtask

    // [REQ_LEAP_YEAR_CALCULATION] Century non-leap year
    task automatic test_century_nonleap_year;
        begin
            // 2100 is not leap year (divisible by 100, not 400)
            wb_write({2'h0, 14'h2100, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2100;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h03)
                $fatal(1, "[REQ_LEAP_YEAR_CALCULATION] FAIL: 2100 treated as leap year");
            check_state;
        end
    endtask

    // [REQ_LEAP_YEAR_CALCULATION] Non-leap year
    task automatic test_nonleap_year;
        begin
            // 2001 is not leap year
            wb_write({2'h0, 14'h2001, 3'h0, 5'h02, 2'h0, 6'h28});
            exp_day  = 6'h28;
            exp_mon  = 5'h02;
            exp_year = 14'h2001;
            check_state;
            pulse_day;
            if (exp_day !== 6'h01 || exp_mon !== 5'h03)
                $fatal(1, "[REQ_LEAP_YEAR_CALCULATION] FAIL: 2001 treated as leap year");
            check_state;
        end
    endtask

    // [REQ_DAY_VALIDATION] Day zero
    task automatic test_day_zero;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h00});
            exp_day  = 6'h01;  // Should be corrected to 1
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_DAY_VALIDATION] Day overflow (>31)
    task automatic test_day_overflow;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h32});
            exp_day  = 6'h01;  // Should be corrected to 1
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_DAY_VALIDATION] Day BCD invalid (ones > 9)
    task automatic test_day_bcd_invalid;
        begin
            // Write day with ones digit > 9 (e.g., 0x1A)
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h1A});
            exp_day  = 6'h01;  // Should be corrected to 1
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_MONTH_VALIDATION] Month zero
    task automatic test_month_zero;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h00, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;  // Should be corrected to 1
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_MONTH_VALIDATION] Month overflow (>12)
    task automatic test_month_overflow;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h13, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;  // Should be corrected to 1
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_MONTH_VALIDATION] Month BCD invalid (ones > 9)
    task automatic test_month_bcd_invalid;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h1A, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;  // Should be corrected to 1
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_YEAR_BCD_VALIDATION] Year ones invalid
    task automatic test_year_ones_invalid;
        begin
            // Write year with ones digit > 9
            wb_write({2'h0, 14'h200A, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;  // Ones digit reset to 0
            check_state;
        end
    endtask

    // [REQ_YEAR_BCD_VALIDATION] Year tens invalid
    task automatic test_year_tens_invalid;
        begin
            wb_write({2'h0, 14'h20A0, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;  // Tens digit reset to 0
            check_state;
        end
    endtask

    // [REQ_YEAR_BCD_VALIDATION] Year hundreds invalid
    task automatic test_year_hundreds_invalid;
        begin
            wb_write({2'h0, 14'h2A00, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;  // Hundreds digit reset to 0
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write day
    task automatic test_write_day;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h15});
            exp_day  = 6'h15;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write month
    task automatic test_write_month;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h06, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h06;
            exp_year = 14'h2000;
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write year
    task automatic test_write_year;
        begin
            wb_write({2'h0, 14'h2025, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2025;
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write day disabled (0xFF in day byte)
    task automatic test_write_day_disabled;
        begin
            // Set initial state
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h10});
            exp_day  = 6'h10;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;

            // Write with day byte = 0xFF (all ones for byte containing day), should not update day
            // Day is in bits [5:0], the byte is bits [7:0]. 0xFF in that byte means no update.
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h3F});
            // Day should remain 0x10
            if (exp_day !== 6'h10)
                $fatal(1, "[REQ_WISHBONE_WRITE] FAIL: Day updated when disabled");
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write month disabled (0xFF in month byte)
    task automatic test_write_month_disabled;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h05, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h05;
            exp_year = 14'h2000;
            check_state;

            // Write with month byte = 0xFF (all ones for byte containing month), should not update month
            // Month is in bits [12:8], the byte is bits [15:8]. 0xFF in that byte means no update.
            wb_write({2'h0, 14'h2000, 3'h0, 5'h1F, 2'h0, 6'h01});
            if (exp_mon !== 5'h05)
                $fatal(1, "[REQ_WISHBONE_WRITE] FAIL: Month updated when disabled");
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write year disabled (0xFF in year bytes)
    task automatic test_write_year_disabled;
        begin
            wb_write({2'h0, 14'h2005, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2005;
            check_state;

            // Write with year bytes = 0xFFFF (all ones for bytes containing year), should not update year
            // Year is in bits [29:16], the bytes are bits [31:16]. 0xFFFF in those bytes means no update.
            wb_write({2'h0, 14'h3FFF, 3'h0, 5'h01, 2'h0, 6'h01});
            if (exp_year !== 14'h2005)
                $fatal(1, "[REQ_WISHBONE_WRITE] FAIL: Year updated when disabled");
            check_state;
        end
    endtask

    // [REQ_WISHBONE_WRITE] Write all disabled
    task automatic test_write_all_disabled;
        begin
            wb_write({2'h0, 14'h2000, 3'h0, 5'h01, 2'h0, 6'h01});
            exp_day  = 6'h01;
            exp_mon  = 5'h01;
            exp_year = 14'h2000;
            check_state;

            // Write all disabled (0xFF in each byte)
            wb_write({2'h0, 14'h3FFF, 3'h0, 5'h1F, 2'h0, 6'h3F});
            if (exp_day !== 6'h01 || exp_mon !== 5'h01 || exp_year !== 14'h2000)
                $fatal(1, "[REQ_WISHBONE_WRITE] FAIL: Registers updated when all disabled");
            check_state;
        end
    endtask

    // [REQ_WISHBONE_READ] Read operation
    task automatic test_read_operation;
        reg [31:0] read_data;
        begin
            wb_write({2'h0, 14'h2020, 3'h0, 5'h12, 2'h0, 6'h31});
            exp_day  = 6'h31;
            exp_mon  = 5'h12;
            exp_year = 14'h2020;
            wb_read(read_data);
            if (read_data !== {2'h0, 14'h2020, 3'h0, 5'h12, 2'h0, 6'h31})
                $fatal(1, "[REQ_WISHBONE_READ] FAIL: Read data mismatch");
        end
    endtask

    // [REQ_WISHBONE_READ] Ack asserted
    task automatic test_ack_asserted;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1)
                $fatal(1, "[REQ_WISHBONE_READ] FAIL: o_wb_ack not asserted");
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // [REQ_WISHBONE_READ] No stall
    task automatic test_no_stall;
        begin
            if (o_wb_stall !== 1'b0)
                $fatal(1, "[REQ_WISHBONE_READ] FAIL: o_wb_stall asserted");
        end
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        init;

        $display("=== Starting RTC Date Testbench ===");

        // Check stall is always 0
        test_no_stall;

        // Wishbone read tests
        test_ack_asserted;
        test_read_operation;

        // Wishbone write tests
        test_write_day;
        test_write_month;
        test_write_year;
        test_write_day_disabled;
        test_write_month_disabled;
        test_write_year_disabled;
        test_write_all_disabled;

        // Day increment tests
        test_day_increment;
        test_day_tens_increment;
        test_last_day_reset;

        // Month increment tests
        test_month_increment;
        test_month_tens_increment;
        test_year_end_reset;

        // Year increment tests
        test_year_ones_increment;
        test_year_tens_increment;
        test_year_hundreds_increment;
        test_year_thousands_increment;

        // Last day of month tests
        test_january_last_day;
        test_february_leap_last_day;
        test_february_nonleap_last_day;
        test_april_last_day;
        test_december_last_day;
        test_invalid_month;
        test_february_leap_not_last_day;
        test_ordinary_non_last_day;

        // Last day of year tests
        test_december_last_day_year;
        test_not_december;

        // Leap year calculation tests
        test_leap_year;
        test_century_leap_year;
        test_century_nonleap_year;
        test_nonleap_year;

        // Day validation tests
        test_day_zero;
        test_day_overflow;
        test_day_bcd_invalid;

        // Month validation tests
        test_month_zero;
        test_month_overflow;
        test_month_bcd_invalid;

        // Year BCD validation tests
        test_year_ones_invalid;
        test_year_tens_invalid;
        test_year_hundreds_invalid;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
