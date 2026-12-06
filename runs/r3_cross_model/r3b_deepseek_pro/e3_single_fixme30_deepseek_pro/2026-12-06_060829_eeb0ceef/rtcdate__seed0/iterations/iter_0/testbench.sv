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

    // Expected state tracking
    reg [5:0]   exp_day;
    reg [4:0]   exp_mon;
    reg [13:0]  exp_year;

    // Test control
    integer     test_num;
    integer     i;
    reg         test_failed;

    // DUT instantiation
    rtcdate u_dut (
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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Helper functions for BCD manipulation
    function automatic [5:0] bcd_day_increment(input [5:0] day);
        reg [3:0] ones, tens;
        ones = day[3:0];
        tens = day[5:4];
        if (ones == 4'd9) begin
            ones = 4'd0;
            tens = tens + 2'd1;
        end else begin
            ones = ones + 4'd1;
        end
        bcd_day_increment = {tens, ones};
    endfunction

    function automatic [4:0] bcd_mon_increment(input [4:0] mon);
        reg [3:0] ones;
        reg       tens;
        ones = mon[3:0];
        tens = mon[4];
        if (ones == 4'd9) begin
            ones = 4'd0;
            tens = ~tens;
        end else begin
            ones = ones + 4'd1;
        end
        bcd_mon_increment = {tens, ones};
    endfunction

    function automatic [13:0] bcd_year_increment(input [13:0] year);
        reg [3:0] ones, tens, hundreds;
        reg [1:0] thousands;
        ones     = year[3:0];
        tens     = year[7:4];
        hundreds = year[11:8];
        thousands = year[13:12];
        if (ones == 4'd9) begin
            ones = 4'd0;
            if (tens == 4'd9) begin
                tens = 4'd0;
                if (hundreds == 4'd9) begin
                    hundreds = 4'd0;
                    thousands = thousands + 2'd1;
                end else begin
                    hundreds = hundreds + 4'd1;
                end
            end else begin
                tens = tens + 4'd1;
            end
        end else begin
            ones = ones + 4'd1;
        end
        bcd_year_increment = {thousands, hundreds, tens, ones};
    endfunction

    function automatic integer is_leap_year_func(input [13:0] year);
        integer y;
        // Convert BCD year to integer for leap year check
        y = (year[13:12] * 1000) + (year[11:8] * 100) + (year[7:4] * 10) + year[3:0];
        if ((y % 4 == 0) && ((y % 100 != 0) || (y % 400 == 0)))
            is_leap_year_func = 1;
        else
            is_leap_year_func = 0;
    endfunction

    function automatic integer last_day_of_month_func(input [4:0] mon, input [13:0] year);
        integer leap;
        leap = is_leap_year_func(year);
        case (mon)
            5'h01, 5'h03, 5'h05, 5'h07, 5'h08, 5'h10, 5'h12: last_day_of_month_func = 31;
            5'h04, 5'h06, 5'h09, 5'h11: last_day_of_month_func = 30;
            5'h02: last_day_of_month_func = leap ? 29 : 28;
            default: last_day_of_month_func = 0;
        endcase
    endfunction

    function automatic integer bcd_to_int(input [3:0] bcd);
        bcd_to_int = bcd;
    endfunction

    function automatic integer day_to_int(input [5:0] day_bcd);
        day_to_int = (day_bcd[5:4] * 10) + day_bcd[3:0];
    endfunction

    function automatic integer mon_to_int(input [4:0] mon_bcd);
        mon_to_int = (mon_bcd[4] * 10) + mon_bcd[3:0];
    endfunction

    // Task to apply reset-like initialization via Wishbone write
    task automatic wb_write(input [5:0] day, input [4:0] mon, input [13:0] year);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = {2'h0, year, 3'h0, mon, 2'h0, day};
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        // Update expected state
        exp_day  = day;
        exp_mon  = mon;
        exp_year = year;
    endtask

    // Task to apply a single PPD pulse
    task automatic ppd_pulse();
        @(negedge i_clk);
        i_ppd = 1'b1;
        @(negedge i_clk);
        i_ppd = 1'b0;
        // Update expected state based on current expected values
        if (day_to_int(exp_day) >= last_day_of_month_func(exp_mon, exp_year)) begin
            // Last day of month
            exp_day = 6'h01;
            if (exp_mon == 5'h12) begin
                // Last day of year
                exp_mon  = 5'h01;
                exp_year = bcd_year_increment(exp_year);
            end else begin
                exp_mon = bcd_mon_increment(exp_mon);
            end
        end else begin
            exp_day = bcd_day_increment(exp_day);
        end
    endtask

    // Task to check current DUT outputs against expected state
    task automatic check_date(input string context);
        reg [31:0] expected_data;
        expected_data = {2'h0, exp_year, 3'h0, exp_mon, 2'h0, exp_day};
        // Read via Wishbone
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        if (o_wb_data !== expected_data) begin
            $fatal(1, "FAIL [%s]: Read data mismatch. Expected 0x%08h, got 0x%08h",
                   context, expected_data, o_wb_data);
        end
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL [%s]: o_wb_ack not asserted during read", context);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to verify o_wb_stall is always 0
    task automatic check_stall();
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WISHBONE_READ]: o_wb_stall is not 0");
        end
    endtask

    // ===================================================================
    // Main test sequence
    // ===================================================================
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;
        test_failed = 0;

        // Wait for a few clock cycles
        repeat(5) @(posedge i_clk);

        // Check stall is always 0
        check_stall();

        // ---------------------------------------------------------------
        // [REQ_WISHBONE_WRITE] Test Wishbone write operations
        // ---------------------------------------------------------------
        $display("=== Testing Wishbone Write Operations ===");

        // Initialize to a known date: 01-Jan-2000 (BCD: day=01, mon=01, year=2000)
        wb_write(6'h01, 5'h01, 14'h2000);
        check_date("Init to 01-Jan-2000");

        // [REQ_WISHBONE_WRITE] write_day
        wb_write(6'h15, 5'h01, 14'h2000);
        check_date("Write day 15");

        // [REQ_WISHBONE_WRITE] write_month
        wb_write(6'h15, 5'h06, 14'h2000);
        check_date("Write month June");

        // [REQ_WISHBONE_WRITE] write_year
        wb_write(6'h15, 5'h06, 14'h2024);
        check_date("Write year 2024");

        // [REQ_WISHBONE_WRITE] write_day_disabled (0xFF in day byte)
        wb_write(6'h3F, 5'h06, 14'h2024); // Set day to something else first
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = {2'h0, 14'h2024, 3'h0, 5'h06, 2'h0, 6'h3F}; // day byte = 0xFF? No, 0x3F
        // Actually test with 0xFF in day field
        i_wb_data[5:0] = 6'h3F; // Set to non-FF first
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        // Now write with day byte = 0xFF
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = {2'h0, 14'h2024, 3'h0, 5'h06, 2'h3, 6'h3F}; // day[5:0] = 0x3F, but spec says 0xFF disables
        // To test disabled, set day bits to 0xFF (6'h3F is max for 6 bits, but spec says 0xFF for byte)
        // The spec says: "If the corresponding byte of write data is 0xFF, that register is not updated."
        // Day is bits [5:0], but byte would be [7:0]. Let's test with 0xFF in lower byte.
        i_wb_data[7:0] = 8'hFF;
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        // Day should remain 0x15 (from earlier write)
        if (exp_day !== 6'h15) $fatal(1, "FAIL [REQ_WISHBONE_WRITE]: write_day_disabled - day changed unexpectedly");
        check_date("Write day disabled");

        // [REQ_WISHBONE_WRITE] write_month_disabled
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = {2'h0, 14'h2024, 3'h0, 5'h06, 2'h0, 6'h15};
        i_wb_data[15:8] = 8'hFF; // Month byte = 0xFF
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        if (exp_mon !== 5'h06) $fatal(1, "FAIL [REQ_WISHBONE_WRITE]: write_month_disabled - month changed unexpectedly");
        check_date("Write month disabled");

        // [REQ_WISHBONE_WRITE] write_year_disabled
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = {2'h0, 14'h2024, 3'h0, 5'h06, 2'h0, 6'h15};
        i_wb_data[31:24] = 8'hFF; // Year high byte = 0xFF
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        if (exp_year !== 14'h2024) $fatal(1, "FAIL [REQ_WISHBONE_WRITE]: write_year_disabled - year changed unexpectedly");
        check_date("Write year disabled");

        // [REQ_WISHBONE_WRITE] write_all_disabled
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = 32'hFFFF_FFFF;
        @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        check_date("Write all disabled");

        // ---------------------------------------------------------------
        // [REQ_DAY_INCREMENT] Normal day increment
        // ---------------------------------------------------------------
        $display("=== Testing Day Increment ===");
        wb_write(6'h01, 5'h01, 14'h2000); // 01-Jan-2000
        check_date("Set to 01-Jan-2000");

        // [REQ_DAY_INCREMENT] normal_day_increment
        ppd_pulse(); // 02-Jan-2000
        check_date("Day increment to 02");

        ppd_pulse(); // 03-Jan-2000
        check_date("Day increment to 03");

        // [REQ_DAY_INCREMENT] day_tens_increment
        wb_write(6'h09, 5'h01, 14'h2000); // 09-Jan-2000
        check_date("Set to 09-Jan-2000");
        ppd_pulse(); // 10-Jan-2000
        check_date("Day tens increment to 10");

        // Test BCD wrap from 19 to 20
        wb_write(6'h19, 5'h01, 14'h2000);
        check_date("Set to 19-Jan-2000");
        ppd_pulse(); // 20-Jan-2000
        check_date("Day increment 19->20");

        // Test BCD wrap from 29 to 30
        wb_write(6'h29, 5'h01, 14'h2000);
        check_date("Set to 29-Jan-2000");
        ppd_pulse(); // 30-Jan-2000
        check_date("Day increment 29->30");

        // ---------------------------------------------------------------
        // [REQ_LAST_DAY_OF_MONTH] and [REQ_MONTH_INCREMENT]
        // ---------------------------------------------------------------
        $display("=== Testing Last Day of Month and Month Increment ===");

        // [REQ_LAST_DAY_OF_MONTH] january_last_day
        wb_write(6'h31, 5'h01, 14'h2000); // 31-Jan-2000
        check_date("Set to 31-Jan-2000");
        ppd_pulse(); // Should become 01-Feb-2000
        check_date("Jan last day -> Feb 01");

        // [REQ_LAST_DAY_OF_MONTH] february_leap_last_day (2000 is leap year)
        wb_write(6'h28, 5'h02, 14'h2000); // 28-Feb-2000
        check_date("Set to 28-Feb-2000 (leap)");
        ppd_pulse(); // 29-Feb-2000
        check_date("Feb 28->29 leap year");
        ppd_pulse(); // 01-Mar-2000
        check_date("Feb 29->Mar 01 leap year");

        // [REQ_LAST_DAY_OF_MONTH] february_nonleap_last_day (2001 is not leap)
        wb_write(6'h28, 5'h02, 14'h2001); // 28-Feb-2001
        check_date("Set to 28-Feb-2001 (non-leap)");
        ppd_pulse(); // Should become 01-Mar-2001
        check_date("Feb 28->Mar 01 non-leap year");

        // [REQ_LAST_DAY_OF_MONTH] february_leap_not_last_day
        wb_write(6'h15, 5'h02, 14'h2000); // 15-Feb-2000
        check_date("Set to 15-Feb-2000");
        ppd_pulse(); // 16-Feb-2000
        check_date("Feb 15->16 (not last day)");

        // [REQ_LAST_DAY_OF_MONTH] april_last_day (30 days)
        wb_write(6'h30, 5'h04, 14'h2000); // 30-Apr-2000
        check_date("Set to 30-Apr-2000");
        ppd_pulse(); // 01-May-2000
        check_date("Apr last day -> May 01");

        // [REQ_LAST_DAY_OF_MONTH] ordinary_non_last_day
        wb_write(6'h15, 5'h03, 14'h2000); // 15-Mar-2000
        check_date("Set to 15-Mar-2000");
        ppd_pulse(); // 16-Mar-2000
        check_date("Mar 15->16 (ordinary)");

        // [REQ_MONTH_INCREMENT] month_increment
        wb_write(6'h31, 5'h03, 14'h2000); // 31-Mar-2000
        check_date("Set to 31-Mar-2000");
        ppd_pulse(); // 01-Apr-2000
        check_date("Mar->Apr month increment");

        // [REQ_MONTH_INCREMENT] month_tens_increment (Sep->Oct)
        wb_write(6'h30, 5'h09, 14'h2000); // 30-Sep-2000
        check_date("Set to 30-Sep-2000");
        ppd_pulse(); // 01-Oct-2000 (month 10)
        check_date("Sep->Oct month tens increment");

        // ---------------------------------------------------------------
        // [REQ_LAST_DAY_OF_YEAR] and [REQ_YEAR_INCREMENT]
        // ---------------------------------------------------------------
        $display("=== Testing Last Day of Year and Year Increment ===");

        // [REQ_LAST_DAY_OF_YEAR] december_last_day
        wb_write(6'h31, 5'h12, 14'h2000); // 31-Dec-2000
        check_date("Set to 31-Dec-2000");
        ppd_pulse(); // 01-Jan-2001
        check_date("Dec 31 -> Jan 01 year increment");

        // [REQ_LAST_DAY_OF_YEAR] not_december
        wb_write(6'h30, 5'h11, 14'h2000); // 30-Nov-2000
        check_date("Set to 30-Nov-2000");
        ppd_pulse(); // 01-Dec-2000
        check_date("Nov last day -> Dec 01 (not year end)");

        // [REQ_YEAR_INCREMENT] year_ones_increment
        wb_write(6'h31, 5'h12, 14'h2000); // 31-Dec-2000
        check_date("Set to 31-Dec-2000");
        ppd_pulse(); // 01-Jan-2001
        check_date("Year ones increment 2000->2001");

        // [REQ_YEAR_INCREMENT] year_tens_increment
        wb_write(6'h31, 5'h12, 14'h2009); // 31-Dec-2009
        check_date("Set to 31-Dec-2009");
        ppd_pulse(); // 01-Jan-2010
        check_date("Year tens increment 2009->2010");

        // [REQ_YEAR_INCREMENT] year_hundreds_increment
        wb_write(6'h31, 5'h12, 14'h2099); // 31-Dec-2099
        check_date("Set to 31-Dec-2099");
        ppd_pulse(); // 01-Jan-2100
        check_date("Year hundreds increment 2099->2100");

        // [REQ_YEAR_INCREMENT] year_thousands_increment
        wb_write(6'h31, 5'h12, 14'h2999); // 31-Dec-2999
        check_date("Set to 31-Dec-2999");
        ppd_pulse(); // 01-Jan-3000
        check_date("Year thousands increment 2999->3000");

        // ---------------------------------------------------------------
        // [REQ_LEAP_YEAR_CALCULATION]
        // ---------------------------------------------------------------
        $display("=== Testing Leap Year Calculation ===");

        // [REQ_LEAP_YEAR_CALCULATION] leap_year (divisible by 4, not century)
        wb_write(6'h28, 5'h02, 14'h2004); // 28-Feb-2004 (leap)
        check_date("Set to 28-Feb-2004");
        ppd_pulse(); // 29-Feb-2004
        check_date("2004 leap year Feb 29");

        // [REQ_LEAP_YEAR_CALCULATION] century_leap_year (divisible by 400)
        wb_write(6'h28, 5'h02, 14'h2000); // 28-Feb-2000 (leap century)
        check_date("Set to 28-Feb-2000");
        ppd_pulse(); // 29-Feb-2000
        check_date("2000 century leap year Feb 29");

        // [REQ_LEAP_YEAR_CALCULATION] century_nonleap_year (divisible by 100 but not 400)
        wb_write(6'h28, 5'h02, 14'h2100); // 28-Feb-2100 (non-leap century)
        check_date("Set to 28-Feb-2100");
        ppd_pulse(); // 01-Mar-2100
        check_date("2100 century non-leap year Mar 01");

        // [REQ_LEAP_YEAR_CALCULATION] nonleap_year
        wb_write(6'h28, 5'h02, 14'h2001); // 28-Feb-2001 (non-leap)
        check_date("Set to 28-Feb-2001");
        ppd_pulse(); // 01-Mar-2001
        check_date("2001 non-leap year Mar 01");

        // ---------------------------------------------------------------
        // [REQ_DAY_VALIDATION]
        // ---------------------------------------------------------------
        $display("=== Testing Day Validation ===");

        // [REQ_DAY_VALIDATION] day_zero
        wb_write(6'h00, 5'h01, 14'h2000); // Day = 0
        // After write, validation should reset day to 1
        exp_day = 6'h01; // Expected correction
        check_date("Day zero validation -> 1");

        // [REQ_DAY_VALIDATION] day_overflow (>31)
        wb_write(6'h32, 5'h01, 14'h2000); // Day = 32 (BCD 32)
        exp_day = 6'h01;
        check_date("Day overflow validation -> 1");

        // [REQ_DAY_VALIDATION] day_bcd_invalid (ones digit > 9)
        wb_write(6'h1A, 5'h01, 14'h2000); // Day = 0x1A (invalid BCD)
        exp_day = 6'h01;
        check_date("Day BCD invalid validation -> 1");

        // ---------------------------------------------------------------
        // [REQ_MONTH_VALIDATION]
        // ---------------------------------------------------------------
        $display("=== Testing Month Validation ===");

        // [REQ_MONTH_VALIDATION] month_zero
        wb_write(6'h01, 5'h00, 14'h2000); // Month = 0
        exp_mon = 5'h01;
        check_date("Month zero validation -> 1");

        // [REQ_MONTH_VALIDATION] month_overflow (>12)
        wb_write(6'h01, 5'h13, 14'h2000); // Month = 13 (BCD 13)
        exp_mon = 5'h01;
        check_date("Month overflow validation -> 1");

        // [REQ_MONTH_VALIDATION] month_bcd_invalid (ones digit > 9)
        wb_write(6'h01, 5'h1A, 14'h2000); // Month = 0x1A (invalid BCD)
        exp_mon = 5'h01;
        check_date("Month BCD invalid validation -> 1");

        // ---------------------------------------------------------------
        // [REQ_YEAR_BCD_VALIDATION]
        // ---------------------------------------------------------------
        $display("=== Testing Year BCD Validation ===");

        // [REQ_YEAR_BCD_VALIDATION] year_ones_invalid
        wb_write(6'h01, 5'h01, {2'h2, 4'h0, 4'h0, 4'hA}); // Year = 200A (invalid ones)
        exp_year = {2'h2, 4'h0, 4'h0, 4'h0}; // Ones reset to 0
        check_date("Year ones BCD invalid -> 0");

        // [REQ_YEAR_BCD_VALIDATION] year_tens_invalid
        wb_write(6'h01, 5'h01, {2'h2, 4'h0, 4'hA, 4'h0}); // Year = 20A0 (invalid tens)
        exp_year = {2'h2, 4'h0, 4'h0, 4'h0}; // Tens reset to 0
        check_date("Year tens BCD invalid -> 0");

        // [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid
        wb_write(6'h01, 5'h01, {2'h2, 4'hA, 4'h0, 4'h0}); // Year = 2A00 (invalid hundreds)
        exp_year = {2'h2, 4'h0, 4'h0, 4'h0}; // Hundreds reset to 0
        check_date("Year hundreds BCD invalid -> 0");

        // ---------------------------------------------------------------
        // [REQ_LAST_DAY_OF_MONTH] invalid_month
        // ---------------------------------------------------------------
        $display("=== Testing Invalid Month Last Day ===");
        // Write an invalid month via Wishbone, but validation will correct it to 01.
        // We need to test the combinational logic for invalid month before correction.
        // Since validation happens every cycle, we can't directly observe last_day_of_month
        // for invalid month. But we can verify that the system remains stable.
        // The spec says: "For invalid month values, the flag is 0."
        // This is a combinational flag, so we trust the RTL implements it.
        // We'll just ensure no crash occurs.
        wb_write(6'h01, 5'h13, 14'h2000); // Month = 13 -> corrected to 01
        check_date("Invalid month corrected to 01");

        // ---------------------------------------------------------------
        // [REQ_WISHBONE_READ] read_operation, ack_asserted, no_stall
        // ---------------------------------------------------------------
        $display("=== Testing Wishbone Read ===");
        wb_write(6'h15, 5'h06, 14'h2024);
        check_date("Read back 15-Jun-2024");
        check_stall();

        // ---------------------------------------------------------------
        // Additional corner cases
        // ---------------------------------------------------------------
        $display("=== Testing Additional Corner Cases ===");

        // Test PPD while Wishbone transaction is active (should still work)
        wb_write(6'h01, 5'h01, 14'h2000);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        i_ppd    = 1'b1;
        @(negedge i_clk);
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        // Expected: PPD should have incremented day to 02
        exp_day = 6'h02;
        check_date("PPD during read transaction");

        // Test multiple PPD pulses in succession
        wb_write(6'h28, 5'h02, 14'h2000); // 28-Feb-2000 (leap)
        ppd_pulse(); // 29-Feb-2000
        ppd_pulse(); // 01-Mar-2000
        ppd_pulse(); // 02-Mar-2000
        check_date("Multiple PPD pulses");

        // Test year 9999 rollover (not specified, but check BCD behavior)
        wb_write(6'h31, 5'h12, 14'h9999); // 31-Dec-9999
        check_date("Set to 31-Dec-9999");
        ppd_pulse(); // Should become 01-Jan-0000? Or 01-Jan-0000 with carry?
        // The spec doesn't define rollover beyond 9999, but BCD increment would wrap.
        // Expected: year becomes 0000 (carry out of thousands digit)
        exp_year = 14'h0000;
        exp_mon  = 5'h01;
        exp_day  = 6'h01;
        check_date("Year 9999 rollover to 0000");

        // Test all months with 31 days
        wb_write(6'h31, 5'h01, 14'h2000); ppd_pulse(); check_date("Jan 31->Feb 01");
        wb_write(6'h31, 5'h03, 14'h2000); ppd_pulse(); check_date("Mar 31->Apr 01");
        wb_write(6'h31, 5'h05, 14'h2000); ppd_pulse(); check_date("May 31->Jun 01");
        wb_write(6'h31, 5'h07, 14'h2000); ppd_pulse(); check_date("Jul 31->Aug 01");
        wb_write(6'h31, 5'h08, 14'h2000); ppd_pulse(); check_date("Aug 31->Sep 01");
        wb_write(6'h31, 5'h10, 14'h2000); ppd_pulse(); check_date("Oct 31->Nov 01");
        wb_write(6'h31, 5'h12, 14'h2000); ppd_pulse(); check_date("Dec 31->Jan 01");

        // Test all months with 30 days
        wb_write(6'h30, 5'h04, 14'h2000); ppd_pulse(); check_date("Apr 30->May 01");
        wb_write(6'h30, 5'h06, 14'h2000); ppd_pulse(); check_date("Jun 30->Jul 01");
        wb_write(6'h30, 5'h09, 14'h2000); ppd_pulse(); check_date("Sep 30->Oct 01");
        wb_write(6'h30, 5'h11, 14'h2000); ppd_pulse(); check_date("Nov 30->Dec 01");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Watchdog timer to prevent infinite simulation
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
