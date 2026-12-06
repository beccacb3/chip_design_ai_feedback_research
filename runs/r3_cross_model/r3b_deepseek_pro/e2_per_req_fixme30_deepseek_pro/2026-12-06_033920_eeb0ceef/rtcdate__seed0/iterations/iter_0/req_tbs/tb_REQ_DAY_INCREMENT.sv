module tb_REQ_DAY_INCREMENT;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    wire         o_wb_stall;
    wire  [31:0] o_wb_data;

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

    // Expected state tracking
    logic [5:0] exp_day;   // BCD: [5:4] tens, [3:0] ones
    logic [3:0] exp_mon;   // BCD month (not tested here, but needed for last-day logic)
    logic [7:0] exp_year;  // BCD year (not tested here, but needed for leap-year logic)

    // Helper function: convert BCD to integer
    function automatic int bcd_to_int(input logic [5:0] bcd);
        return (bcd[5:4] * 10) + bcd[3:0];
    endfunction

    // Helper function: convert integer to BCD (day format: 6 bits)
    function automatic logic [5:0] int_to_bcd_day(input int val);
        logic [5:0] result;
        result[5:4] = (val / 10) % 10;
        result[3:0] = val % 10;
        return result;
    endfunction

    // Helper function: convert integer to BCD (month format: 4 bits)
    function automatic logic [3:0] int_to_bcd_mon(input int val);
        return val[3:0]; // months 1-12 fit in 4-bit BCD
    endfunction

    // Helper function: convert integer to BCD (year format: 8 bits)
    function automatic logic [7:0] int_to_bcd_year(input int val);
        logic [7:0] result;
        result[7:4] = (val / 10) % 10;
        result[3:0] = val % 10;
        return result;
    endfunction

    // Helper function: check if year is leap year
    function automatic int is_leap_year(input int year);
        if ((year % 400) == 0) return 1;
        if ((year % 100) == 0) return 0;
        if ((year % 4) == 0) return 1;
        return 0;
    endfunction

    // Helper function: get last day of month
    function automatic int last_day_of_month(input int month, input int year);
        case (month)
            1, 3, 5, 7, 8, 10, 12: return 31;
            4, 6, 9, 11:            return 30;
            2:                      return is_leap_year(year) ? 29 : 28;
            default:                return 31;
        endcase
    endfunction

    // Task: write date via Wishbone
    task automatic wb_write(input logic [3:0] mon, input logic [5:0] day, input logic [7:0] year);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        i_wb_data = {16'h0000, year, mon, day[5:0]};
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        @(posedge i_clk);
    endtask

    // Task: pulse i_ppd for one clock cycle
    task automatic pulse_ppd();
        @(posedge i_clk);
        i_ppd = 1;
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk); // let DUT process
    endtask

    // Task: check current day against expected
    task automatic check_day(input logic [5:0] expected, input string context);
        logic [5:0] actual;
        // Read via Wishbone
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we  = 0;
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        actual = o_wb_data[5:0];
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);

        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: expected day=0x%h (%0d), got 0x%h (%0d)",
                   context, expected, bcd_to_int(expected), actual, bcd_to_int(actual));
        end
    endtask

    // Task: initialize DUT to a known date
    task automatic init_date(input int day, input int month, input int year);
        exp_day  = int_to_bcd_day(day);
        exp_mon  = int_to_bcd_mon(month);
        exp_year = int_to_bcd_year(year);
        wb_write(exp_mon, exp_day, exp_year);
        check_day(exp_day, "init_date check");
    endtask

    // Task: apply ppd and update expected day
    task automatic apply_ppd_and_update();
        int current_day_int;
        int current_mon_int;
        int current_year_int;
        int last_day;

        current_day_int  = bcd_to_int(exp_day);
        current_mon_int  = exp_mon;  // BCD month 1-12 fits in 4 bits
        current_year_int = bcd_to_int(exp_year);
        last_day         = last_day_of_month(current_mon_int, current_year_int);

        pulse_ppd();

        if (current_day_int == last_day) begin
            exp_day = int_to_bcd_day(1);
            // Month/year rollover not tested here, but we track for completeness
            if (current_mon_int == 12) begin
                exp_mon  = int_to_bcd_mon(1);
                exp_year = int_to_bcd_year(current_year_int + 1);
            end else begin
                exp_mon = int_to_bcd_mon(current_mon_int + 1);
            end
        end else begin
            exp_day = int_to_bcd_day(current_day_int + 1);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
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

        // ---------------------------------------------------------------
        // Test 1: normal_day_increment
        // Increment from day 1 through day 9, verify BCD ones digit wraps
        // ---------------------------------------------------------------
        $display("=== Test: normal_day_increment ===");
        init_date(1, 1, 2023); // Jan 1, 2023 (non-leap year)

        // Increment from 1 to 9
        for (int i = 1; i < 9; i++) begin
            apply_ppd_and_update();
            check_day(exp_day, $sformatf("normal_day_increment: after ppd to day %0d", i+1));
        end

        // ---------------------------------------------------------------
        // Test 2: day_tens_increment
        // Increment from day 9 to day 10, verify tens digit increments
        // ---------------------------------------------------------------
        $display("=== Test: day_tens_increment ===");
        // We are at day 9, one more ppd should go to day 10
        apply_ppd_and_update(); // 9 -> 10
        check_day(exp_day, "day_tens_increment: 9 -> 10");

        // Continue incrementing through 19 -> 20
        for (int i = 10; i < 19; i++) begin
            apply_ppd_and_update();
            check_day(exp_day, $sformatf("day_tens_increment: after ppd to day %0d", i+1));
        end
        // Now at day 19, next ppd -> 20
        apply_ppd_and_update(); // 19 -> 20
        check_day(exp_day, "day_tens_increment: 19 -> 20");

        // Increment through 29 -> 30
        for (int i = 20; i < 29; i++) begin
            apply_ppd_and_update();
            check_day(exp_day, $sformatf("day_tens_increment: after ppd to day %0d", i+1));
        end
        apply_ppd_and_update(); // 29 -> 30
        check_day(exp_day, "day_tens_increment: 29 -> 30");

        // ---------------------------------------------------------------
        // Test 3: last_day_reset
        // Test month-end rollover for various months
        // ---------------------------------------------------------------
        $display("=== Test: last_day_reset ===");

        // --- 3a: 31-day month (January) ---
        init_date(31, 1, 2023);
        apply_ppd_and_update(); // 31 -> 1, month -> 2
        check_day(exp_day, "last_day_reset: Jan 31 -> Feb 1");
        if (exp_mon !== 4'h2) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=2 after Jan 31");

        // --- 3b: 30-day month (April) ---
        init_date(30, 4, 2023);
        apply_ppd_and_update(); // 30 -> 1, month -> 5
        check_day(exp_day, "last_day_reset: Apr 30 -> May 1");
        if (exp_mon !== 4'h5) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=5 after Apr 30");

        // --- 3c: February non-leap year (28 days) ---
        init_date(28, 2, 2023);
        apply_ppd_and_update(); // 28 -> 1, month -> 3
        check_day(exp_day, "last_day_reset: Feb 28 (non-leap) -> Mar 1");
        if (exp_mon !== 4'h3) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=3 after Feb 28 non-leap");

        // --- 3d: February leap year (29 days) ---
        init_date(29, 2, 2024); // 2024 is leap year
        apply_ppd_and_update(); // 29 -> 1, month -> 3
        check_day(exp_day, "last_day_reset: Feb 29 (leap) -> Mar 1");
        if (exp_mon !== 4'h3) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=3 after Feb 29 leap");

        // --- 3e: December 31 rollover to next year ---
        init_date(31, 12, 2023);
        apply_ppd_and_update(); // 31 -> 1, month -> 1, year -> 2024
        check_day(exp_day, "last_day_reset: Dec 31 -> Jan 1");
        if (exp_mon !== 4'h1) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=1 after Dec 31");
        if (exp_year !== 8'h24) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected year=24 after Dec 31 2023");

        // --- 3f: Additional corner: day 9 to 10 across month boundary? Not applicable.
        // Test BCD wrap: 39 -> 40? Day max is 31, so tens digit max is 3.
        // Test day 29 -> 30 -> 31 -> 1 for 31-day month
        init_date(29, 1, 2023);
        apply_ppd_and_update(); // 29 -> 30
        check_day(exp_day, "last_day_reset: 29 -> 30");
        apply_ppd_and_update(); // 30 -> 31
        check_day(exp_day, "last_day_reset: 30 -> 31");
        apply_ppd_and_update(); // 31 -> 1
        check_day(exp_day, "last_day_reset: 31 -> 1");

        // --- 3g: Test century leap year rule ---
        // 1900 is not leap year (divisible by 100 but not 400)
        init_date(28, 2, 1900);
        apply_ppd_and_update(); // 28 -> 1, month -> 3
        check_day(exp_day, "last_day_reset: Feb 28 1900 (non-leap century) -> Mar 1");
        if (exp_mon !== 4'h3) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=3 after Feb 28 1900");

        // 2000 is leap year (divisible by 400)
        init_date(29, 2, 2000);
        apply_ppd_and_update(); // 29 -> 1, month -> 3
        check_day(exp_day, "last_day_reset: Feb 29 2000 (leap century) -> Mar 1");
        if (exp_mon !== 4'h3) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] last_day_reset: expected month=3 after Feb 29 2000");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
