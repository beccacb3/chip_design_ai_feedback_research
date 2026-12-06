module tb_REQ_DAY_INCREMENT;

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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Expected date tracking — use integers to avoid truncation bugs
    integer exp_day_int;   // 1..31
    integer exp_mon_int;   // 1..12
    integer exp_year_int;  // 0..99

    // Helper function: convert integer day to BCD format [5:0]
    function automatic [5:0] int_to_bcd_day(input int val);
        int tens;
        int ones;
        tens = val / 10;
        ones = val % 10;
        int_to_bcd_day = { tens[1:0], ones[3:0] };
    endfunction

    // Helper function: check if year is leap year
    function automatic int is_leap_year(input int year);
        if (year % 400 == 0) return 1;
        if (year % 100 == 0) return 0;
        if (year % 4 == 0)   return 1;
        return 0;
    endfunction

    // Helper function: days in month
    function automatic int days_in_month(input int mon, input int year);
        case (mon)
            1,3,5,7,8,10,12: return 31;
            4,6,9,11:        return 30;
            2:               return is_leap_year(year) ? 29 : 28;
            default:         return 31;
        endcase
    endfunction

    // Task: Wishbone write to set date registers
    task automatic wb_write(input int year, input int mon, input int day);
        reg [5:0] bcd_day;
        bcd_day = int_to_bcd_day(day);
        i_wb_data = {16'h0000, year[7:0], mon[3:0], bcd_day[5:0]};
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        @(posedge i_clk);
    endtask

    // Task: generate a single i_ppd pulse
    task automatic pulse_ppd;
        @(negedge i_clk);
        i_ppd = 1;
        @(negedge i_clk);
        i_ppd = 0;
        @(posedge i_clk);  // let DUT process the pulse
    endtask

    // Task: check current date via Wishbone read
    task automatic check_date(input int exp_y, input int exp_m, input int exp_d);
        reg [31:0] rd_data;
        reg [5:0]  exp_bcd_day;
        integer    rd_day_int;
        integer    rd_mon_int;
        integer    rd_year_int;

        exp_bcd_day = int_to_bcd_day(exp_d);

        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 0;
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        rd_data = o_wb_data;
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        @(posedge i_clk);

        // Extract fields from read data
        rd_day_int  = (rd_data[5:4] * 10) + rd_data[3:0];
        rd_mon_int  = rd_data[9:6];
        rd_year_int = rd_data[23:16];

        if (rd_data[5:0] !== exp_bcd_day)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Day mismatch: expected %h (int %0d), got %h (int %0d)",
                   exp_bcd_day, exp_d, rd_data[5:0], rd_day_int);
        if (rd_data[9:6] !== exp_m[3:0])
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Month mismatch: expected %0d, got %0d",
                   exp_m, rd_mon_int);
        if (rd_data[23:16] !== exp_y[7:0])
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Year mismatch: expected %0d, got %0d",
                   exp_y, rd_year_int);
    endtask

    // Task: update expected date after one day increment
    task automatic advance_expected_date;
        integer last_day;
        last_day = days_in_month(exp_mon_int, exp_year_int);
        if (exp_day_int == last_day) begin
            exp_day_int = 1;
            if (exp_mon_int == 12) begin
                exp_mon_int  = 1;
                exp_year_int = exp_year_int + 1;
            end else begin
                exp_mon_int = exp_mon_int + 1;
            end
        end else begin
            exp_day_int = exp_day_int + 1;
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        i_clk    = 0;
        i_ppd    = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we  = 0;
        i_wb_data = 32'h0;

        // Wait for reset-like stabilization
        repeat(5) @(posedge i_clk);

        // --------------------------------------------------------
        // TEST 1: normal_day_increment
        // Set date to 2024-01-05 (non-boundary day)
        // --------------------------------------------------------
        exp_year_int = 24;
        exp_mon_int  = 1;
        exp_day_int  = 5;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);

        // Apply 3 pulses, check each step
        repeat (3) begin
            pulse_ppd();
            advance_expected_date();
            check_date(exp_year_int, exp_mon_int, exp_day_int);
        end

        // --------------------------------------------------------
        // TEST 2: day_tens_increment
        // Set date to 2024-01-09 (ones digit = 9, tens = 0)
        // --------------------------------------------------------
        exp_year_int = 24;
        exp_mon_int  = 1;
        exp_day_int  = 9;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);

        // One pulse: 09 -> 10 (tens digit increments, ones wraps to 0)
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 10)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment failed: expected 10, got %0d", exp_day_int);

        // Continue from 10 to 11
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);

        // Test 19 -> 20
        exp_day_int = 19;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 20)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment from 19 failed: expected 20, got %0d", exp_day_int);

        // Test 29 -> 30
        exp_day_int = 29;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 30)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment from 29 failed: expected 30, got %0d", exp_day_int);

        // --------------------------------------------------------
        // TEST 3: last_day_reset
        // Test month boundary (non-December)
        // --------------------------------------------------------
        // January 31 -> February 1
        exp_year_int = 24;
        exp_mon_int  = 1;
        exp_day_int  = 31;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 2)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Month boundary Jan->Feb failed");

        // February 28 -> February 29 (leap year 2024)
        exp_day_int = 28;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 29 || exp_mon_int != 2)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 28->29 leap year failed");

        // February 29 -> March 1 (leap year)
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 3)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 29->Mar 1 leap year failed");

        // Test non-leap year: 2023-02-28 -> 2023-03-01
        exp_year_int = 23;
        exp_mon_int  = 2;
        exp_day_int  = 28;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 3)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 28->Mar 1 non-leap year failed");

        // Test year boundary: 2023-12-31 -> 2024-01-01
        exp_year_int = 23;
        exp_mon_int  = 12;
        exp_day_int  = 31;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 1 || exp_year_int != 24)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Year boundary Dec 31->Jan 1 failed");

        // Test 30-day month: April 30 -> May 1
        exp_year_int = 24;
        exp_mon_int  = 4;
        exp_day_int  = 30;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 5)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] 30-day month boundary Apr->May failed");

        // Test 31-day month: July 31 -> August 1
        exp_year_int = 24;
        exp_mon_int  = 7;
        exp_day_int  = 31;
        wb_write(exp_year_int, exp_mon_int, exp_day_int);
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year_int, exp_mon_int, exp_day_int);
        if (exp_day_int != 1 || exp_mon_int != 8)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] 31-day month boundary Jul->Aug failed");

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
