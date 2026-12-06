`timescale 1ns/1ps

// ===== Requirement Group: REQ_LAST_DAY_OF_MONTH =====
module tb_REQ_LAST_DAY_OF_MONTH;
    reg __req_done = 1'b0;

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

    // Instantiate DUT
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

    // Wishbone write helper task
    task automatic wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Wait for ack
            while (!o_wb_ack) @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Wishbone read helper task
    task automatic wb_read;
        output [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Set date via Wishbone: data[31:16]=year, [15:8]=month, [7:0]=day
    task automatic set_date;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        reg [31:0]   wdata;
        begin
            wdata = {year, month, day};
            wb_write(wdata);
        end
    endtask

    // Pulse i_ppd for one clock cycle
    task automatic pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
        end
    endtask

    // Read current date from DUT
    task automatic read_date;
        output [15:0] year;
        output [7:0]  month;
        output [7:0]  day;
        reg [31:0]    rdata;
        begin
            wb_read(rdata);
            year  = rdata[31:16];
            month = rdata[15:8];
            day   = rdata[7:0];
        end
    endtask

    // Check that advancing one day from a given date yields the expected next date
    task automatic check_next_day;
        input [15:0] cur_year;
        input [7:0]  cur_month;
        input [7:0]  cur_day;
        input [15:0] exp_year;
        input [7:0]  exp_month;
        input [7:0]  exp_day;
        reg [15:0]    rd_year;
        reg [7:0]     rd_month;
        reg [7:0]     rd_day;
        begin
            set_date(cur_year, cur_month, cur_day);
            pulse_ppd();
            read_date(rd_year, rd_month, rd_day);
            if (rd_year !== exp_year || rd_month !== exp_month || rd_day !== exp_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] From %04d-%02d-%02d expected %04d-%02d-%02d, got %04d-%02d-%02d",
                       cur_year, cur_month, cur_day, exp_year, exp_month, exp_day, rd_year, rd_month, rd_day); end
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to ensure DUT is ready
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Scenario: january_last_day
        // January has 31 days. Day 31 should roll to Feb 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd1, 8'd31, 16'd2023, 8'd2, 8'd1);

        // ------------------------------------------------------------
        // Scenario: february_leap_last_day
        // Leap year (2024 divisible by 4, not century). Feb 29 -> Mar 1.
        // ------------------------------------------------------------
        check_next_day(16'd2024, 8'd2, 8'd29, 16'd2024, 8'd3, 8'd1);

        // ------------------------------------------------------------
        // Scenario: february_nonleap_last_day
        // Non-leap year (2023). Feb 28 -> Mar 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd2, 8'd28, 16'd2023, 8'd3, 8'd1);

        // ------------------------------------------------------------
        // Scenario: april_last_day
        // April has 30 days. Day 30 -> May 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd4, 8'd30, 16'd2023, 8'd5, 8'd1);

        // ------------------------------------------------------------
        // Scenario: december_last_day
        // December 31 -> January 1 of next year.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd12, 8'd31, 16'd2024, 8'd1, 8'd1);

        // ------------------------------------------------------------
        // Scenario: invalid_month
        // Month 13 is invalid. Specification says last_day_of_month flag = 0.
        // The DUT should not treat it as last day; day should increment normally.
        // We set month=13, day=15, expect day=16, month=13, year unchanged.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd13, 8'd15, 16'd2023, 8'd13, 8'd16);

        // ------------------------------------------------------------
        // Scenario: february_leap_not_last_day
        // Leap year, Feb 28 is not last day. Should go to Feb 29.
        // ------------------------------------------------------------
        check_next_day(16'd2024, 8'd2, 8'd28, 16'd2024, 8'd2, 8'd29);

        // ------------------------------------------------------------
        // Scenario: ordinary_non_last_day
        // Ordinary day in middle of month (March 15 -> March 16).
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd3, 8'd15, 16'd2023, 8'd3, 8'd16);

        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LAST_DAY_OF_YEAR =====
module tb_REQ_LAST_DAY_OF_YEAR;
    reg __req_done = 1'b0;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    logic        o_wb_stall;
    logic [31:0] o_wb_data;

    // Instantiate DUT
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

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Pulse i_ppd for one cycle
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
    endtask

    // Read current date via Wishbone
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Check last_day_of_year flag indirectly by reading date after i_ppd
    // The DUT does not expose last_day_of_year directly, but we can verify
    // its effect: if last_day_of_year is true, then after i_ppd, day=1, mon=1, year++.
    // If last_day_of_month is true but not last_day_of_year, mon++ and day=1, year unchanged.
    // We set specific dates and pulse i_ppd, then read back to verify behavior.

    // Helper to set date via Wishbone
    // Date format: o_wb_data = {year[15:0], mon[7:0], day[7:0]}
    // Write format: i_wb_data = {year[15:0], mon[7:0], day[7:0]}
    task automatic set_date(input [15:0] year, input [7:0] mon, input [7:0] day);
        logic [31:0] wdata;
        wdata = {year, mon, day};
        wb_write(wdata);
    endtask

    // Helper to read and check date
    task automatic check_date(input [15:0] exp_year, input [7:0] exp_mon, input [7:0] exp_day);
        logic [31:0] rdata;
        wb_read(rdata);
        if (rdata[31:16] != exp_year) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Year mismatch: expected %0d, got %0d", exp_year, rdata[31:16]); end
        end
        if (rdata[15:8] != exp_mon) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Month mismatch: expected %0d, got %0d", exp_mon, rdata[15:8]); end
        end
        if (rdata[7:0] != exp_day) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Day mismatch: expected %0d, got %0d", exp_day, rdata[7:0]); end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait a few cycles for reset-like settling
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Scenario: december_last_day
        // Set date to Dec 31, 2023 (non-leap year). After i_ppd, should become Jan 1, 2024.
        // ------------------------------------------------------------
        $display("Test: december_last_day (Dec 31 -> Jan 1 next year)");
        set_date(16'd2023, 8'd12, 8'd31);
        check_date(16'd2023, 8'd12, 8'd31);
        pulse_ppd();
        check_date(16'd2024, 8'd1, 8'd1);

        // Also test leap year Dec 31 -> Jan 1
        $display("Test: december_last_day leap year (Dec 31, 2024 -> Jan 1, 2025)");
        set_date(16'd2024, 8'd12, 8'd31);
        check_date(16'd2024, 8'd12, 8'd31);
        pulse_ppd();
        check_date(16'd2025, 8'd1, 8'd1);

        // ------------------------------------------------------------
        // Scenario: not_december
        // Test various months that are not December, last day of month.
        // After i_ppd, month increments, day=1, year unchanged.
        // ------------------------------------------------------------
        // January 31 -> Feb 1
        $display("Test: not_december (Jan 31 -> Feb 1)");
        set_date(16'd2023, 8'd1, 8'd31);
        check_date(16'd2023, 8'd1, 8'd31);
        pulse_ppd();
        check_date(16'd2023, 8'd2, 8'd1);

        // February 28 non-leap -> Mar 1
        $display("Test: not_december (Feb 28 non-leap -> Mar 1)");
        set_date(16'd2023, 8'd2, 8'd28);
        check_date(16'd2023, 8'd2, 8'd28);
        pulse_ppd();
        check_date(16'd2023, 8'd3, 8'd1);

        // February 29 leap year -> Mar 1
        $display("Test: not_december (Feb 29 leap -> Mar 1)");
        set_date(16'd2024, 8'd2, 8'd29);
        check_date(16'd2024, 8'd2, 8'd29);
        pulse_ppd();
        check_date(16'd2024, 8'd3, 8'd1);

        // April 30 -> May 1
        $display("Test: not_december (Apr 30 -> May 1)");
        set_date(16'd2023, 8'd4, 8'd30);
        check_date(16'd2023, 8'd4, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd5, 8'd1);

        // June 30 -> July 1
        $display("Test: not_december (Jun 30 -> Jul 1)");
        set_date(16'd2023, 8'd6, 8'd30);
        check_date(16'd2023, 8'd6, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd7, 8'd1);

        // September 30 -> Oct 1
        $display("Test: not_december (Sep 30 -> Oct 1)");
        set_date(16'd2023, 8'd9, 8'd30);
        check_date(16'd2023, 8'd9, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd10, 8'd1);

        // November 30 -> Dec 1
        $display("Test: not_december (Nov 30 -> Dec 1)");
        set_date(16'd2023, 8'd11, 8'd30);
        check_date(16'd2023, 8'd11, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd12, 8'd1);

        // Also test a non-last-day in a non-December month: day should just increment
        $display("Test: not_december non-last-day (Mar 15 -> Mar 16)");
        set_date(16'd2023, 8'd3, 8'd15);
        check_date(16'd2023, 8'd3, 8'd15);
        pulse_ppd();
        check_date(16'd2023, 8'd3, 8'd16);

        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LEAP_YEAR_CALCULATION =====
module tb_REQ_LEAP_YEAR_CALCULATION;
    reg __req_done = 1'b0;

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

    // Instantiate DUT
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

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write to set the year register
    // The DUT expects data in a specific format. Based on typical RTC implementations,
    // we assume the year is stored in bits [31:16], month in [15:8], day in [7:0].
    // We write only the year field, keeping month and day at valid values (e.g., 1).
    task automatic wb_write_year(input [15:0] year);
        begin
            // Wait for a falling edge to avoid races, then set up the bus
            @(negedge i_clk);
            i_wb_cyc   = 1'b1;
            i_wb_stb   = 1'b1;
            i_wb_we    = 1'b1;
            // Pack: year in upper 16 bits, month=1, day=1
            i_wb_data  = {year, 8'd1, 8'd1};
            // Wait for ack
            @(posedge i_clk);
            // Wait for ack to be asserted (should be immediate in this design)
            // The spec says o_wb_ack is set in response to valid cycle and strobe.
            // We'll wait one more posedge to be safe.
            @(negedge i_clk);
            i_wb_cyc   = 1'b0;
            i_wb_stb   = 1'b0;
            i_wb_we    = 1'b0;
            i_wb_data  = 32'h0;
            // Allow a cycle for the write to take effect
            @(posedge i_clk);
        end
    endtask

    // Task: Read back the date via Wishbone
    task automatic wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc   = 1'b1;
            i_wb_stb   = 1'b1;
            i_wb_we    = 1'b0;
            i_wb_data  = 32'h0;
            @(posedge i_clk);
            // Sample data after ack
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc   = 1'b0;
            i_wb_stb   = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Function to compute expected leap year flag
    function automatic logic is_leap_year_func(input [15:0] year);
        logic year_divisible_by_four;
        logic century_year;
        logic four_century_year;
        begin
            year_divisible_by_four = (year % 4 == 0);
            century_year           = (year % 100 == 0);
            four_century_year      = (year % 400 == 0);
            is_leap_year_func = year_divisible_by_four && (!century_year || four_century_year);
        end
    endfunction

    // Test procedure
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to ensure DUT is out of any initial state
        repeat(5) @(posedge i_clk);

        // Test cases for leap year calculation
        // We write a year, then read back and check the year field.
        // The DUT does not expose is_leap_year directly, but we can verify
        // the date increment behavior on Feb 28 to infer leap year logic.
        // However, the requirement is to verify the is_leap_year flag computation.
        // Since the flag is internal, we must test it indirectly by setting the date
        // to Feb 28 of a given year, pulsing i_ppd, and checking if the date becomes
        // Feb 29 (leap year) or Mar 1 (non-leap year).

        // Helper task: set date to Feb 28 of a given year, pulse ppd, check result
        // Expected next day: Feb 29 if leap, Mar 1 if not.
        // We'll use a task to avoid repetition.

        // Test 1: Non-leap year (e.g., 2023)
        test_leap_year_scenario(16'd2023, 1'b0, "nonleap_year 2023");

        // Test 2: Leap year divisible by 4 but not century (e.g., 2024)
        test_leap_year_scenario(16'd2024, 1'b1, "leap_year 2024");

        // Test 3: Century non-leap year (e.g., 1900)
        test_leap_year_scenario(16'd1900, 1'b0, "century_nonleap_year 1900");

        // Test 4: Century leap year (e.g., 2000)
        test_leap_year_scenario(16'd2000, 1'b1, "century_leap_year 2000");

        // Additional corner: year 2100 (century non-leap)
        test_leap_year_scenario(16'd2100, 1'b0, "century_nonleap_year 2100");

        // Additional corner: year 2400 (century leap)
        test_leap_year_scenario(16'd2400, 1'b1, "century_leap_year 2400");

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to set date to Feb 28 of a given year, pulse ppd, and verify next day
    task automatic test_leap_year_scenario(
        input [15:0] year,
        input logic  expect_leap,
        input string scenario_name
    );
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [7:0]  read_mon;
        reg [7:0]  read_day;
        reg [7:0]  expected_day;
        reg [7:0]  expected_mon;
        begin
            // Set date to Feb 28 of the given year via Wishbone
            // Pack: year, month=2, day=28
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {year, 8'd2, 8'd28};
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            i_wb_data = 32'h0;
            @(posedge i_clk);

            // Verify write was successful by reading back
            wb_read(read_data);
            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];
            if (read_year !== year || read_mon !== 8'd2 || read_day !== 8'd28) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write verification failed for %s. Expected year=%0d mon=2 day=28, got year=%0d mon=%0d day=%0d",
                       scenario_name, year, read_year, read_mon, read_day); end
            end

            // Pulse i_ppd for one clock cycle
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(posedge i_clk);

            // Read back the date
            wb_read(read_data);
            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];

            // Determine expected values
            if (expect_leap) begin
                expected_day = 8'd29;
                expected_mon = 8'd2;
            end else begin
                expected_day = 8'd1;
                expected_mon = 8'd3;
            end

            // Check results
            if (read_year !== year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year changed unexpectedly for %s. Expected %0d, got %0d",
                       scenario_name, year, read_year); end
            end
            if (read_mon !== expected_mon) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month mismatch for %s. Expected %0d, got %0d",
                       scenario_name, expected_mon, read_mon); end
            end
            if (read_day !== expected_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day mismatch for %s. Expected %0d, got %0d",
                       scenario_name, expected_day, read_day); end
            end

            // Additional check: if leap year, ensure we can go from Feb 29 to Mar 1
            if (expect_leap) begin
                // Now date is Feb 29. Pulse ppd again and expect Mar 1.
                @(negedge i_clk);
                i_ppd = 1'b1;
                @(posedge i_clk);
                @(negedge i_clk);
                i_ppd = 1'b0;
                @(posedge i_clk);

                wb_read(read_data);
                read_year = read_data[31:16];
                read_mon  = read_data[15:8];
                read_day  = read_data[7:0];

                if (read_year !== year) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year changed unexpectedly on Feb29->Mar1 for %s. Expected %0d, got %0d",
                           scenario_name, year, read_year); end
                end
                if (read_mon !== 8'd3) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month should be March after Feb29 for %s. Got %0d",
                           scenario_name, read_mon); end
                end
                if (read_day !== 8'd1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day should be 1 after Feb29 for %s. Got %0d",
                           scenario_name, read_day); end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_DAY_VALIDATION =====
module tb_REQ_DAY_VALIDATION;
    reg __req_done = 1'b0;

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

    // Instantiate DUT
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

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        @(negedge i_clk);
    endtask

    // Helper to extract day from o_wb_data
    // According to spec, o_wb_data format: {year, month, day}
    // Assuming day is in bits [7:0], month [15:8], year [31:16]
    function automatic logic [7:0] get_day(logic [31:0] wb_data);
        return wb_data[7:0];
    endfunction

    // Check day value via Wishbone read
    task automatic check_day(input logic [7:0] expected, input string reason);
        logic [31:0] rd_data;
        wb_read(rd_data);
        if (get_day(rd_data) !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s - Expected day=%0d, got %0d",
                   reason, expected, get_day(rd_data)); end
        end
    endtask

    // Initialize DUT to a known state
    task automatic init_dut();
        // Write a valid date: day=15, month=6, year=2024
        // Format: year[31:16], month[15:8], day[7:0]
        wb_write({16'd2024, 8'd6, 8'd15});
        // Verify initial state
        check_day(8'd15, "Initial state check");
    endtask

    // Test: day_zero
    task automatic test_day_zero();
        // Write day=0 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd0});
        // After write, the DUT should correct day=0 to day=1
        check_day(8'd1, "day_zero: day=0 should be corrected to 1");
    endtask

    // Test: day_overflow (day > 31)
    task automatic test_day_overflow();
        // Write day=32 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd32});
        // After write, the DUT should correct day=32 to day=1
        check_day(8'd1, "day_overflow: day=32 should be corrected to 1");

        // Also test day=255 (max 8-bit)
        wb_write({16'd2024, 8'd6, 8'd255});
        check_day(8'd1, "day_overflow: day=255 should be corrected to 1");
    endtask

    // Test: day_bcd_invalid (BCD ones digit > 9)
    // BCD ones digit > 9 means the lower nibble (bits [3:0]) > 4'b1001 (9)
    task automatic test_day_bcd_invalid();
        // Write day with ones digit = 0xA (10 decimal, invalid BCD)
        // 8'h1A: tens=1, ones=0xA (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h1A});
        check_day(8'd1, "day_bcd_invalid: day=0x1A (ones=0xA) should be corrected to 1");

        // Write day with ones digit = 0xF (15 decimal, invalid BCD)
        // 8'h2F: tens=2, ones=0xF (invalid BCD)
        wb_write({16'd2024, 8'd6, 8'h2F});
        check_day(8'd1, "day_bcd_invalid: day=0x2F (ones=0xF) should be corrected to 1");

        // Write day with ones digit = 0x9 (valid BCD) - should NOT be corrected
        // 8'h19: tens=1, ones=9 (valid BCD, value 19)
        wb_write({16'd2024, 8'd6, 8'h19});
        check_day(8'h19, "day_bcd_invalid: day=0x19 (valid BCD) should remain unchanged");

        // Write day with ones digit = 0x0 (valid BCD) - should NOT be corrected
        // 8'h10: tens=1, ones=0 (valid BCD, value 10)
        wb_write({16'd2024, 8'd6, 8'h10});
        check_day(8'h10, "day_bcd_invalid: day=0x10 (valid BCD) should remain unchanged");
    endtask

    // Test: day validation happens on every clock cycle (not just writes)
    task automatic test_continuous_validation();
        logic [31:0] rd_data;

        // Write a valid day first
        wb_write({16'd2024, 8'd6, 8'd15});
        check_day(8'd15, "Continuous validation: initial valid day");

        // Now write an invalid day (0)
        wb_write({16'd2024, 8'd6, 8'd0});
        check_day(8'd1, "Continuous validation: day=0 corrected to 1");

        // Wait a few clock cycles and verify it stays corrected
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'd1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 1 after correction"); end
        end

        // Write another invalid day (BCD invalid)
        wb_write({16'd2024, 8'd6, 8'h3A});
        check_day(8'd1, "Continuous validation: day=0x3A corrected to 1");

        // Wait a few clock cycles and verify
        repeat(5) @(posedge i_clk);
        wb_read(rd_data);
        if (get_day(rd_data) !== 8'd1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Continuous validation: day should remain 1 after BCD correction"); end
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
        i_wb_data = 32'd0;

        // Wait for reset/initialization
        repeat(10) @(posedge i_clk);

        // Initialize DUT to known state
        init_dut();

        // Run all tests
        $display("Running test: day_zero");
        test_day_zero();

        $display("Running test: day_overflow");
        test_day_overflow();

        $display("Running test: day_bcd_invalid");
        test_day_bcd_invalid();

        $display("Running test: continuous_validation");
        test_continuous_validation();

        // All tests passed
        $display("PASS: [REQ_DAY_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_YEAR_BCD_VALIDATION =====
module tb_REQ_YEAR_BCD_VALIDATION;
    reg __req_done = 1'b0;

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

    // Wishbone write task
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Helper to extract BCD digits from year field
    // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    // Year is 16 bits: hundreds (bits 15:12), tens (bits 11:8), ones (bits 7:4), plus unused nibble (bits 3:0)
    function automatic logic [3:0] get_year_ones(logic [31:0] data);
        return data[7:4];
    endfunction

    function automatic logic [3:0] get_year_tens(logic [31:0] data);
        return data[11:8];
    endfunction

    function automatic logic [3:0] get_year_hundreds(logic [31:0] data);
        return data[15:12];
    endfunction

    // Test procedure
    initial begin
        logic [31:0] read_data;
        logic [3:0]  ones, tens, hundreds;

        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit = 0xA (invalid BCD)
        // Expected: ones digit reset to 0
        // ------------------------------------------------------------
        // Set year to 0x0A (ones=0xA, tens=0, hundreds=0), month=1, day=1
        wb_write(32'h000A_01_01);
        wb_read(read_data);
        ones = get_year_ones(read_data);
        if (ones != 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %h", ones); end
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit = 0xB (invalid BCD)
        // Expected: tens digit reset to 0
        // ------------------------------------------------------------
        wb_write(32'h00B0_01_01);
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %h", tens); end
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit = 0xC (invalid BCD)
        // Expected: hundreds digit reset to 0
        // ------------------------------------------------------------
        wb_write(32'h0C00_01_01);
        wb_read(read_data);
        hundreds = get_year_hundreds(read_data);
        if (hundreds != 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %h", hundreds); end
        end

        // ------------------------------------------------------------
        // Additional check: multiple invalid digits simultaneously
        // Write year with all three digits invalid
        // Expected: all reset to 0
        // ------------------------------------------------------------
        wb_write(32'h0DEF_01_01);
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'h0 || tens != 4'h0 || hundreds != 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multiple_invalid: expected all zeros, got ones=%h tens=%h hundreds=%h",
                   ones, tens, hundreds); end
        end

        // ------------------------------------------------------------
        // Check that valid BCD digits are preserved
        // Write year 0x1234 (all valid BCD)
        // Expected: all digits unchanged
        // ------------------------------------------------------------
        wb_write(32'h1234_01_01);
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'h4 || tens != 4'h3 || hundreds != 4'h2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_preserved: expected ones=4 tens=3 hundreds=2, got ones=%h tens=%h hundreds=%h",
                   ones, tens, hundreds); end
        end

        // ------------------------------------------------------------
        // Verify correction happens on every clock cycle (not just write)
        // Write valid year, then write invalid year, check immediately
        // ------------------------------------------------------------
        wb_write(32'h1234_01_01);
        wb_write(32'h1A34_01_01);  // tens invalid
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_correction: expected tens=0 after invalid write, got %h", tens); end
        end

        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WISHBONE_WRITE =====
module tb_REQ_WISHBONE_WRITE;
    reg __req_done = 1'b0;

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
    reg [5:0]  exp_day;
    reg [4:0]  exp_mon;
    reg [13:0] exp_year;

    // Clock generation
    always #5 i_clk = ~i_clk;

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

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Check current date against expected values
    task automatic check_date(input [5:0] check_day, input [4:0] check_mon, input [13:0] check_year);
        reg [31:0] read_data;
        wb_read(read_data);
        if (read_data[5:0] !== check_day) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Day mismatch. Expected %0d, got %0d", check_day, read_data[5:0]); end
        end
        if (read_data[12:8] !== check_mon) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Month mismatch. Expected %0d, got %0d", check_mon, read_data[12:8]); end
        end
        if (read_data[29:16] !== check_year) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Year mismatch. Expected %0d, got %0d", check_year, read_data[29:16]); end
        end
    endtask

    // Task: Update expected state based on write data
    task automatic update_expected(input [31:0] wdata);
        // Day: bits [5:0], disabled if byte 0 is 0xFF
        if (wdata[7:0] != 8'hFF) begin
            exp_day = wdata[5:0];
        end
        // Month: bits [12:8], disabled if byte 1 is 0xFF
        if (wdata[15:8] != 8'hFF) begin
            exp_mon = wdata[12:8];
        end
        // Year: bits [29:16], disabled if byte 2 is 0xFF
        if (wdata[23:16] != 8'hFF) begin
            exp_year = wdata[29:16];
        end
    endtask

    // Task: Initialize DUT to a known state via writes
    task automatic init_date(input [5:0] day, input [4:0] mon, input [13:0] year);
        reg [31:0] init_data;
        init_data = {2'b0, year, 3'b0, mon, 2'b0, day};
        wb_write(init_data);
        exp_day  = day;
        exp_mon  = mon;
        exp_year = year;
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

        // Wait for a few clock cycles for DUT to settle
        repeat(5) @(negedge i_clk);

        // Initialize to a known date: 15/06/2023
        init_date(6'd15, 5'd6, 14'd2023);
        check_date(exp_day, exp_mon, exp_year);

        // ============================================
        // Test 1: write_day
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = {2'b0, exp_year, 3'b0, exp_mon, 2'b0, 6'd28};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_day");
        end

        // ============================================
        // Test 2: write_month
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = {2'b0, exp_year, 3'b0, 5'd12, 2'b0, exp_day};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_month");
        end

        // ============================================
        // Test 3: write_year
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = {2'b0, 14'd2024, 3'b0, exp_mon, 2'b0, exp_day};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_year");
        end

        // ============================================
        // Test 4: write_day_disabled (byte 0 = 0xFF)
        // ============================================
        begin
            reg [31:0] wdata;
            // Set day byte to 0xFF, change month and year
            wdata = {2'b0, 14'd2025, 3'b0, 5'd3, 8'hFF};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_day_disabled");
        end

        // ============================================
        // Test 5: write_month_disabled (byte 1 = 0xFF)
        // ============================================
        begin
            reg [31:0] wdata;
            // Set month byte to 0xFF, change day and year
            wdata = {2'b0, 14'd2026, 8'hFF, 2'b0, 6'd10};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_month_disabled");
        end

        // ============================================
        // Test 6: write_year_disabled (byte 2 = 0xFF)
        // ============================================
        begin
            reg [31:0] wdata;
            // Set year byte to 0xFF, change day and month
            wdata = {8'hFF, 3'b0, 5'd7, 2'b0, 6'd20};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_year_disabled");
        end

        // ============================================
        // Test 7: write_all_disabled (all bytes 0xFF)
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = 32'hFFFF_FFFF;
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_all_disabled");
        end

        // ============================================
        // Additional corner: write with mixed disabled/enabled
        // ============================================
        begin
            reg [31:0] wdata;
            // Disable day and year, enable month
            wdata = {8'hFF, 3'b0, 5'd11, 8'hFF};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_day_year_disabled_month_enabled");
        end

        // ============================================
        // Additional corner: write with only day enabled
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = {8'hFF, 8'hFF, 2'b0, 6'd1};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_only_day_enabled");
        end

        // ============================================
        // Additional corner: write with only year enabled
        // ============================================
        begin
            reg [31:0] wdata;
            wdata = {2'b0, 14'd2030, 8'hFF, 8'hFF};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_only_year_enabled");
        end

        // ============================================
        // Verify that i_ppd does not interfere with writes
        // ============================================
        begin
            reg [31:0] wdata;
            // Set a known date
            init_date(6'd1, 5'd1, 14'd2000);
            // Pulse i_ppd to advance date
            @(negedge i_clk);
            i_ppd <= 1'b1;
            @(negedge i_clk);
            i_ppd <= 1'b0;
            // Expected: day advances to 2
            exp_day = 6'd2;
            check_date(exp_day, exp_mon, exp_year);
            // Now write a new date while i_ppd is low
            wdata = {2'b0, 14'd2021, 3'b0, 5'd10, 2'b0, 6'd25};
            wb_write(wdata);
            update_expected(wdata);
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_after_ppd");
        end

        // ============================================
        // Verify write during i_ppd high (should still work)
        // ============================================
        begin
            reg [31:0] wdata;
            init_date(6'd10, 5'd5, 14'd2010);
            @(negedge i_clk);
            i_ppd <= 1'b1;
            // Write while i_ppd is high
            wdata = {2'b0, 14'd2015, 3'b0, 5'd8, 2'b0, 6'd15};
            wb_write(wdata);
            update_expected(wdata);
            @(negedge i_clk);
            i_ppd <= 1'b0;
            check_date(exp_day, exp_mon, exp_year);
            $display("PASS: write_during_ppd");
        end

        // ============================================
        // Verify o_wb_stall is always 0
        // ============================================
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] o_wb_stall expected 0, got %b", o_wb_stall); end
        end
        $display("PASS: o_wb_stall_check");

        // All tests passed
        $display("PASS: [REQ_WISHBONE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_LAST_DAY_OF_MONTH u_REQ_LAST_DAY_OF_MONTH();
    tb_REQ_LAST_DAY_OF_YEAR u_REQ_LAST_DAY_OF_YEAR();
    tb_REQ_LEAP_YEAR_CALCULATION u_REQ_LEAP_YEAR_CALCULATION();
    tb_REQ_DAY_VALIDATION u_REQ_DAY_VALIDATION();
    tb_REQ_YEAR_BCD_VALIDATION u_REQ_YEAR_BCD_VALIDATION();
    tb_REQ_WISHBONE_WRITE u_REQ_WISHBONE_WRITE();

    initial begin
        wait (u_REQ_LAST_DAY_OF_MONTH.__req_done && u_REQ_LAST_DAY_OF_YEAR.__req_done && u_REQ_LEAP_YEAR_CALCULATION.__req_done && u_REQ_DAY_VALIDATION.__req_done && u_REQ_YEAR_BCD_VALIDATION.__req_done && u_REQ_WISHBONE_WRITE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
