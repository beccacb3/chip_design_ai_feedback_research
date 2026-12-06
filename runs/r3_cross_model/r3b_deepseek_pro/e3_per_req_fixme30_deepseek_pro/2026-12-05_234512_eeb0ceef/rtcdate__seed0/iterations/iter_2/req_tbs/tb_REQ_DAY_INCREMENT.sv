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

    // Helper function: convert BCD to integer
    function automatic int bcd_to_int;
        input logic [5:0] bcd;
        int tens, ones;
        begin
            tens = bcd[5:4];
            ones = bcd[3:0];
            bcd_to_int = (tens * 10) + ones;
        end
    endfunction

    // Helper function: convert integer to BCD (day format)
    function automatic logic [5:0] int_to_bcd_day;
        input int val;
        logic [5:0] result;
        int tens, ones;
        begin
            tens = (val / 10) % 10;
            ones = val % 10;
            result[5:4] = tens[1:0];
            result[3:0] = ones[3:0];
            int_to_bcd_day = result;
        end
    endfunction

    // Helper function: convert integer to BCD (month format)
    function automatic logic [3:0] int_to_bcd_mon;
        input int val;
        logic [3:0] result;
        int tens, ones;
        begin
            tens = (val / 10) % 10;
            ones = val % 10;
            result[3:0] = {tens[0], ones[3:0]};
            int_to_bcd_mon = result;
        end
    endfunction

    // Helper function: convert integer to BCD (year format, 2 digits)
    function automatic logic [7:0] int_to_bcd_year;
        input int val;
        logic [7:0] result;
        int tens, ones;
        begin
            tens = (val / 10) % 10;
            ones = val % 10;
            result[7:4] = tens[3:0];
            result[3:0] = ones[3:0];
            int_to_bcd_year = result;
        end
    endfunction

    // Task: Wishbone write to set date registers
    task automatic wb_write;
        input logic [3:0] mon;
        input logic [5:0] day;
        input logic [7:0] year;
        begin
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {16'b0, year, mon, day};
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Task: Apply a single i_ppd pulse
    task automatic pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask

    // Task: Check current DUT day value against expected
    task automatic check_day;
        input int expected_int;
        input string context;
        logic [5:0] expected_bcd;
        logic [5:0] actual_bcd;
        int actual_int;
        begin
            expected_bcd = int_to_bcd_day(expected_int);
            // Read back via Wishbone
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b0;
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            actual_bcd = o_wb_data[5:0];
            actual_int = bcd_to_int(actual_bcd);
            if (actual_bcd !== expected_bcd) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Expected day BCD %b (int %0d), got %b (int %0d)",
                       context, expected_bcd, expected_int, actual_bcd, actual_int);
            end
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Task: Initialize DUT to a known date
    task automatic init_date;
        input int day;
        input int mon;
        input int year;
        logic [5:0] bcd_day;
        logic [3:0] bcd_mon;
        logic [7:0] bcd_year;
        begin
            bcd_day  = int_to_bcd_day(day);
            bcd_mon  = int_to_bcd_mon(mon);
            bcd_year = int_to_bcd_year(year);
            wb_write(bcd_mon, bcd_day, bcd_year);
            // Verify initial write
            check_day(day, "init_date check");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for reset-like stabilization
        repeat(5) @(posedge i_clk);

        // ============================================
        // TEST 1: normal_day_increment
        // Increment day from 1 to 9, checking each step
        // ============================================
        $display("TEST: normal_day_increment");
        init_date(1, 1, 23);  // Jan 1, 2023
        for (int d = 2; d <= 9; d++) begin
            pulse_ppd();
            check_day(d, $sformatf("normal_day_increment day %0d", d));
        end

        // ============================================
        // TEST 2: day_tens_increment
        // Increment from 9 to 10, then 19 to 20, etc.
        // ============================================
        $display("TEST: day_tens_increment");
        // Set to day 9
        init_date(9, 1, 23);
        pulse_ppd();
        check_day(10, "day_tens_increment 9->10");

        // Set to day 19
        init_date(19, 1, 23);
        pulse_ppd();
        check_day(20, "day_tens_increment 19->20");

        // Set to day 29
        init_date(29, 1, 23);
        pulse_ppd();
        check_day(30, "day_tens_increment 29->30");

        // ============================================
        // TEST 3: last_day_reset
        // Test month boundaries for various months
        // ============================================
        $display("TEST: last_day_reset");

        // January (31 days)
        init_date(31, 1, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Jan 31->1");

        // February non-leap year (28 days)
        init_date(28, 2, 23);  // 2023 is not leap
        pulse_ppd();
        check_day(1, "last_day_reset Feb 28->1 non-leap");

        // February leap year (29 days)
        init_date(29, 2, 24);  // 2024 is leap
        pulse_ppd();
        check_day(1, "last_day_reset Feb 29->1 leap");

        // March (31 days)
        init_date(31, 3, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Mar 31->1");

        // April (30 days)
        init_date(30, 4, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Apr 30->1");

        // May (31 days)
        init_date(31, 5, 23);
        pulse_ppd();
        check_day(1, "last_day_reset May 31->1");

        // June (30 days)
        init_date(30, 6, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Jun 30->1");

        // July (31 days)
        init_date(31, 7, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Jul 31->1");

        // August (31 days)
        init_date(31, 8, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Aug 31->1");

        // September (30 days)
        init_date(30, 9, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Sep 30->1");

        // October (31 days)
        init_date(31, 10, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Oct 31->1");

        // November (30 days)
        init_date(30, 11, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Nov 30->1");

        // December (31 days)
        init_date(31, 12, 23);
        pulse_ppd();
        check_day(1, "last_day_reset Dec 31->1");

        // ============================================
        // Additional corner: BCD wrap-around within day
        // Check that 09 -> 10 works correctly
        // ============================================
        $display("TEST: BCD wrap 09->10");
        init_date(9, 1, 23);
        pulse_ppd();
        check_day(10, "BCD wrap 09->10");

        // Check 19->20
        init_date(19, 1, 23);
        pulse_ppd();
        check_day(20, "BCD wrap 19->20");

        // Check 29->30
        init_date(29, 1, 23);
        pulse_ppd();
        check_day(30, "BCD wrap 29->30");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
