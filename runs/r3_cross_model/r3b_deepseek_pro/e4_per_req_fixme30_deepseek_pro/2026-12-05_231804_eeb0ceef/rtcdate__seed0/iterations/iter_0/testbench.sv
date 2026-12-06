`timescale 1ns/1ps

// ===== Requirement Group: REQ_YEAR_INCREMENT =====
module tb_REQ_YEAR_INCREMENT;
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
    task wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Pulse i_ppd for one clock cycle
    task pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Read current date via Wishbone
    task wb_read;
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

    // Set date to Dec 31 of given year (year in BCD format)
    task set_dec31;
        input [15:0] year_bcd;
        reg [31:0] wdata;
        begin
            // Write year, month=12, day=31
            wdata = {year_bcd, 8'h12, 8'h31};
            wb_write(wdata);
        end
    endtask

    // Check year value matches expected BCD
    task check_year;
        input [15:0] expected_bcd;
        reg [31:0] rdata;
        begin
            wb_read(rdata);
            if (rdata[31:16] !== expected_bcd) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Year mismatch. Expected %h, got %h",
                       expected_bcd, rdata[31:16]); end
            end
        end
    endtask

    // Convert binary to BCD for year (0-9999)
    function [15:0] bin2bcd;
        input [13:0] bin;
        reg [3:0] thousands, hundreds, tens, ones;
        reg [13:0] remainder;
        begin
            thousands = bin / 1000;
            remainder = bin % 1000;
            hundreds  = remainder / 100;
            remainder = remainder % 100;
            tens      = remainder / 10;
            ones      = remainder % 10;
            bin2bcd   = {thousands[3:0], hundreds[3:0], tens[3:0], ones[3:0]};
        end
    endfunction

    // Test a year increment scenario
    task test_year_increment;
        input [13:0] start_year_bin;  // e.g., 1999
        input [13:0] expected_year_bin; // e.g., 2000
        reg [15:0] start_bcd, expected_bcd;
        begin
            start_bcd    = bin2bcd(start_year_bin);
            expected_bcd = bin2bcd(expected_year_bin);

            // Set date to Dec 31 of start year
            set_dec31(start_bcd);

            // Verify initial year
            check_year(start_bcd);

            // Pulse i_ppd to move to Jan 1 of next year
            pulse_ppd();

            // Verify year incremented correctly
            check_year(expected_bcd);
        end
    endtask

    // Initialize all signals
    initial begin
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait for reset-like stabilization
        repeat(5) @(negedge i_clk);

        // =============================================
        // Scenario: year_ones_increment
        // Year goes from 1999 to 2000 (ones digit 9->0, carry to tens)
        // =============================================
        $display("Test: year_ones_increment (1999 -> 2000)");
        test_year_increment(14'd1999, 14'd2000);

        // =============================================
        // Scenario: year_tens_increment
        // Year goes from 2009 to 2010 (tens digit 0->1, ones 9->0)
        // =============================================
        $display("Test: year_tens_increment (2009 -> 2010)");
        test_year_increment(14'd2009, 14'd2010);

        // =============================================
        // Scenario: year_hundreds_increment
        // Year goes from 2099 to 2100 (hundreds 0->1, tens 9->0, ones 9->0)
        // =============================================
        $display("Test: year_hundreds_increment (2099 -> 2100)");
        test_year_increment(14'd2099, 14'd2100);

        // =============================================
        // Scenario: year_thousands_increment
        // Year goes from 2999 to 3000 (thousands 2->3, hundreds 9->0, tens 9->0, ones 9->0)
        // =============================================
        $display("Test: year_thousands_increment (2999 -> 3000)");
        test_year_increment(14'd2999, 14'd3000);

        // Additional corner: year wrap from 9999 to 0000
        $display("Test: year_wrap (9999 -> 0000)");
        test_year_increment(14'd9999, 14'd0);

        // Additional corner: simple year increment (non-boundary)
        $display("Test: simple year increment (2023 -> 2024)");
        test_year_increment(14'd2023, 14'd2024);

        $display("PASS: [REQ_YEAR_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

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

    // Clock generation: 10 time units period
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

    // Set date via Wishbone and optionally pulse i_ppd to advance
    // The DUT uses i_wb_data[31:16] for year, [15:8] for month, [7:0] for day
    task automatic set_date;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        reg [31:0]   wb_val;
        begin
            wb_val = {year, month, day};
            wb_write(wb_val);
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

    // Read current date from DUT via Wishbone
    task automatic read_date;
        output [15:0] year;
        output [7:0]  month;
        output [7:0]  day;
        reg [31:0]    rd_val;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            rd_val = o_wb_data;
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
            year  = rd_val[31:16];
            month = rd_val[15:8];
            day   = rd_val[7:0];
        end
    endtask

    // Check that the DUT's internal last_day_of_month flag matches expected
    // We infer the flag by observing whether a ppd pulse increments the month.
    // If last_day_of_month is true, after ppd the month should increment and day become 1.
    // If false, after ppd the day should increment and month stay the same.
    task automatic check_last_day_of_month;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        input        expected_last_day;
        reg [15:0]   rd_year;
        reg [7:0]    rd_month;
        reg [7:0]    rd_day;
        begin
            // Set the date
            set_date(year, month, day);
            // Pulse ppd
            pulse_ppd();
            // Read back
            read_date(rd_year, rd_month, rd_day);
            if (expected_last_day) begin
                // Month should have incremented (or year if December)
                if (month == 12) begin
                    if (rd_year != year + 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Year did not increment on last day of December. Expected %0d, got %0d", year+1, rd_year); end
                    end
                    if (rd_month != 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month did not roll over to 1 on last day of December. Got %0d", rd_month); end
                    end
                    if (rd_day != 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not reset to 1 on last day of December. Got %0d", rd_day); end
                    end
                end else begin
                    if (rd_month != month + 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month did not increment on last day. Expected %0d, got %0d", month+1, rd_month); end
                    end
                    if (rd_day != 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not reset to 1 on last day. Got %0d", rd_day); end
                    end
                end
            end else begin
                // Not last day: day should increment, month unchanged
                if (rd_month != month) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month changed when not last day. Expected %0d, got %0d", month, rd_month); end
                end
                if (rd_day != day + 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not increment correctly. Expected %0d, got %0d", day+1, rd_day); end
                end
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

        // Scenario: january_last_day
        // January has 31 days, so day 31 is last day
        check_last_day_of_month(16'd2024, 8'd1, 8'd31, 1'b1);

        // Scenario: february_leap_last_day
        // 2024 is leap year, February has 29 days, day 29 is last day
        check_last_day_of_month(16'd2024, 8'd2, 8'd29, 1'b1);

        // Scenario: february_nonleap_last_day
        // 2023 is not leap year, February has 28 days, day 28 is last day
        check_last_day_of_month(16'd2023, 8'd2, 8'd28, 1'b1);

        // Scenario: april_last_day
        // April has 30 days, day 30 is last day
        check_last_day_of_month(16'd2024, 8'd4, 8'd30, 1'b1);

        // Scenario: december_last_day
        // December has 31 days, day 31 is last day
        check_last_day_of_month(16'd2024, 8'd12, 8'd31, 1'b1);

        // Scenario: invalid_month
        // For invalid month (e.g., 13), last_day_of_month should be 0
        // We set month=13, day=31, expect no month increment (flag=0)
        check_last_day_of_month(16'd2024, 8'd13, 8'd31, 1'b0);

        // Scenario: february_leap_not_last_day
        // 2024 leap year, February day 28 is not last day
        check_last_day_of_month(16'd2024, 8'd2, 8'd28, 1'b0);

        // Scenario: ordinary_non_last_day
        // March 15 is not last day
        check_last_day_of_month(16'd2024, 8'd3, 8'd15, 1'b0);

        // Additional corner: February non-leap day 29 should be invalid and treated as not last day?
        // The spec says for February, last day is when r_day >= 29, or when not leap year and r_day == 28.
        // For non-leap year, day 29 is not last day (flag 0). Let's test that.
        check_last_day_of_month(16'd2023, 8'd2, 8'd29, 1'b0);

        // Additional corner: month with 31 days, day 30 is not last day
        check_last_day_of_month(16'd2024, 8'd1, 8'd30, 1'b0);

        // Additional corner: month with 30 days, day 29 is not last day
        check_last_day_of_month(16'd2024, 8'd4, 8'd29, 1'b0);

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

    // Helper to set date via Wishbone
    // Data format: {year[15:0], month[7:0], day[7:0]} as per typical RTC layout
    // We'll assume: o_wb_data = {r_year[15:0], r_mon[7:0], r_day[7:0]}
    // Write data uses same format.
    task automatic set_date(input int year, month, day);
        logic [31:0] wdata;
        wdata = {16'(year), 8'(month), 8'(day)};
        wb_write(wdata);
    endtask

    // Check that last_day_of_year is asserted (indirectly via date rollover)
    // We cannot directly observe last_day_of_year, but we can observe the effect:
    // If last_day_of_year is true, then on i_ppd, day becomes 1, month becomes 1, year increments.
    // If last_day_of_month is true but not last_day_of_year, month increments, day=1, year unchanged.
    // We'll verify by reading date after ppd.

    // Test variables
    logic [31:0] read_data;
    int read_year, read_month, read_day;

    // Initial block
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to settle
        repeat(5) @(negedge i_clk);

        // ============================================
        // Test 1: december_last_day
        // Set date to December 31, 2023 (non-leap year)
        // After ppd, expect Jan 1, 2024
        // ============================================
        $display("Test 1: december_last_day");
        set_date(2023, 12, 31);

        // Read back to confirm
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2023 || read_month !== 12 || read_day !== 31) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Failed to set date to Dec 31 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end

        // Pulse ppd
        pulse_ppd();

        // Read date after ppd
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];

        // Check that year incremented, month=1, day=1
        if (read_year !== 2024 || read_month !== 1 || read_day !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Dec 31 2023 + 1 day should be Jan 1 2024. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Dec 31 -> Jan 1 next year");

        // ============================================
        // Test 2: not_december
        // Set date to November 30, 2023
        // After ppd, expect Dec 1, 2023 (year unchanged)
        // ============================================
        $display("Test 2: not_december");
        set_date(2023, 11, 30);

        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2023 || read_month !== 11 || read_day !== 30) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Failed to set date to Nov 30 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end

        pulse_ppd();

        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];

        if (read_year !== 2023 || read_month !== 12 || read_day !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Nov 30 2023 + 1 day should be Dec 1 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Nov 30 -> Dec 1 same year");

        // ============================================
        // Additional corner: February 28 in non-leap year
        // Should go to March 1, year unchanged
        // ============================================
        $display("Test 3: February non-leap year last day");
        set_date(2023, 2, 28);
        pulse_ppd();
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2023 || read_month !== 3 || read_day !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 28 2023 + 1 day should be Mar 1 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Feb 28 non-leap -> Mar 1");

        // ============================================
        // Additional corner: February 29 in leap year
        // Should go to March 1, year unchanged
        // ============================================
        $display("Test 4: February leap year last day");
        set_date(2024, 2, 29);
        pulse_ppd();
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2024 || read_month !== 3 || read_day !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 29 2024 + 1 day should be Mar 1 2024. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Feb 29 leap -> Mar 1");

        // ============================================
        // Additional corner: December 31 in leap year
        // ============================================
        $display("Test 5: December 31 leap year");
        set_date(2024, 12, 31);
        pulse_ppd();
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2025 || read_month !== 1 || read_day !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Dec 31 2024 + 1 day should be Jan 1 2025. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Dec 31 leap year -> Jan 1 next year");

        // ============================================
        // Additional corner: Not last day of month (e.g., Jan 15)
        // ============================================
        $display("Test 6: Not last day of month");
        set_date(2023, 1, 15);
        pulse_ppd();
        wb_read(read_data);
        read_year  = read_data[31:16];
        read_month = read_data[15:8];
        read_day   = read_data[7:0];
        if (read_year !== 2023 || read_month !== 1 || read_day !== 16) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Jan 15 2023 + 1 day should be Jan 16 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day); end
        end
        $display("  PASS: Jan 15 -> Jan 16");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LEAP_YEAR_CALCULATION =====
module tb_REQ_LEAP_YEAR_CALCULATION;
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
    task automatic wb_write(input [31:0] data);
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
        @(negedge i_clk);
    endtask

    // Wishbone read task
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

    // Set date via Wishbone: year, month, day
    task automatic set_date(input [15:0] year, input [7:0] month, input [7:0] day);
        logic [31:0] wdata;
        wdata = {year[15:0], month[7:0], day[7:0]};
        wb_write(wdata);
    endtask

    // Read date via Wishbone: returns {year, month, day}
    task automatic get_date(output [15:0] year, output [7:0] month, output [7:0] day);
        logic [31:0] rdata;
        wb_read(rdata);
        year  = rdata[31:16];
        month = rdata[15:8];
        day   = rdata[7:0];
    endtask

    // Check leap year flag indirectly by advancing to Feb 29 and reading back
    // We set a date in February, then pulse i_ppd to see if day becomes 29 or 1 (March)
    // For a leap year, after Feb 28, day should become 29.
    // For a non-leap year, after Feb 28, day should become 1 and month should become 3.
    task automatic check_leap_year(input [15:0] year, input bit expected_leap);
        logic [15:0] r_year;
        logic [7:0]  r_month, r_day;
        // Set date to Feb 28 of the given year
        set_date(year, 8'd2, 8'd28);
        // Pulse i_ppd to advance to next day
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
        // Read back date
        get_date(r_year, r_month, r_day);
        if (expected_leap) begin
            if (r_day != 8'd29 || r_month != 8'd2 || r_year != year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d should be leap year (Feb 29 expected), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day); end
            end
        end else begin
            if (r_day != 8'd1 || r_month != 8'd3 || r_year != year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d should be non-leap year (Mar 1 expected), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clock cycles to ensure DUT is ready
        repeat(5) @(negedge i_clk);

        // Scenario 1: nonleap_year (e.g., 2023)
        check_leap_year(16'd2023, 1'b0);

        // Scenario 2: leap_year (e.g., 2024, divisible by 4, not century)
        check_leap_year(16'd2024, 1'b1);

        // Scenario 3: century_nonleap_year (e.g., 1900, divisible by 100 but not 400)
        check_leap_year(16'd1900, 1'b0);

        // Scenario 4: century_leap_year (e.g., 2000, divisible by 400)
        check_leap_year(16'd2000, 1'b1);

        // Additional corner: year 2100 (century non-leap)
        check_leap_year(16'd2100, 1'b0);

        // Additional corner: year 2400 (century leap)
        check_leap_year(16'd2400, 1'b1);

        // Additional corner: year 0 (leap year? divisible by 4, not century -> leap)
        // Note: Year 0 is a leap year in proleptic Gregorian calendar.
        check_leap_year(16'd0, 1'b1);

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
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

    // Initialization
    initial begin
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to stabilize
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: day_zero
        // Write day=0 via Wishbone, then check that day is reset to 1
        // ------------------------------------------------------------
        // First, set a known valid date: year=2024, month=5, day=15
        wb_write({16'd2024, 8'd5, 8'd15});
        check_day(8'd15, "day_zero: initial valid day check");

        // Now write day=0
        wb_write({16'd2024, 8'd5, 8'd0});
        // After write, the DUT should validate and reset day to 1
        check_day(8'd1, "day_zero: day should be reset to 1");

        // ------------------------------------------------------------
        // Test 2: day_overflow (day > 31)
        // Write day=32, check reset to 1
        // ------------------------------------------------------------
        wb_write({16'd2024, 8'd5, 8'd32});
        check_day(8'd1, "day_overflow: day=32 should be reset to 1");

        // Also test day=255 (max 8-bit)
        wb_write({16'd2024, 8'd5, 8'd255});
        check_day(8'd1, "day_overflow: day=255 should be reset to 1");

        // ------------------------------------------------------------
        // Test 3: day_bcd_invalid
        // BCD ones digit > 9 means lower nibble > 4'b1001
        // Examples: 0x1A (26 decimal, lower nibble 0xA), 0x0F (15, lower 0xF)
        // ------------------------------------------------------------
        // day = 8'h1A (lower nibble = 0xA > 9)
        wb_write({16'd2024, 8'd5, 8'h1A});
        check_day(8'd1, "day_bcd_invalid: day=0x1A should be reset to 1");

        // day = 8'h0F (lower nibble = 0xF > 9)
        wb_write({16'd2024, 8'd5, 8'h0F});
        check_day(8'd1, "day_bcd_invalid: day=0x0F should be reset to 1");

        // day = 8'h2B (lower nibble = 0xB > 9)
        wb_write({16'd2024, 8'd5, 8'h2B});
        check_day(8'd1, "day_bcd_invalid: day=0x2B should be reset to 1");

        // day = 8'h3D (lower nibble = 0xD > 9)
        wb_write({16'd2024, 8'd5, 8'h3D});
        check_day(8'd1, "day_bcd_invalid: day=0x3D should be reset to 1");

        // Also verify that valid BCD days are NOT reset
        // day = 8'h19 (BCD valid, 19 decimal)
        wb_write({16'd2024, 8'd5, 8'h19});
        check_day(8'h19, "day_bcd_valid: day=0x19 should remain 0x19");

        // day = 8'h31 (BCD valid, 31 decimal)
        wb_write({16'd2024, 8'd5, 8'h31});
        check_day(8'h31, "day_bcd_valid: day=0x31 should remain 0x31");

        // day = 8'h09 (BCD valid, 9 decimal)
        wb_write({16'd2024, 8'd5, 8'h09});
        check_day(8'h09, "day_bcd_valid: day=0x09 should remain 0x09");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_DAY_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_MONTH_VALIDATION =====
module tb_REQ_MONTH_VALIDATION;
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

    // Wishbone read task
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

    // Check month value via readback
    task automatic check_month(input [31:0] expected_month);
        reg [31:0] read_data;
        wb_read(read_data);
        // Month is in bits [15:8] according to typical RTC layout
        if (read_data[15:8] !== expected_month[7:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Month mismatch. Expected: %0d, Got: %0d",
                   expected_month[7:0], read_data[15:8]); end
        end
    endtask

    // Pulse a day
    task automatic pulse_day();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
    endtask

    // Initialize DUT to a known state
    task automatic init_dut();
        // Write a valid date: day=15, month=6, year=2024
        // Data format: {year[15:0], month[7:0], day[7:0]} in little-endian style
        // Assuming: o_wb_data = {year[15:0], month[7:0], day[7:0]}
        // Write: year=2024 (0x07E8), month=6, day=15
        wb_write({16'd2024, 8'd6, 8'd15});
    endtask

    // Test: month_zero
    task automatic test_month_zero();
        $display("Running test_month_zero...");
        init_dut();
        // Write month=0 via Wishbone
        wb_write({16'd2024, 8'd0, 8'd15});
        // After write, the DUT should correct month to 1 on next clock edge
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);
        $display("test_month_zero PASSED");
    endtask

    // Test: month_overflow (month > 12)
    task automatic test_month_overflow();
        $display("Running test_month_overflow...");
        init_dut();
        // Write month=13 via Wishbone
        wb_write({16'd2024, 8'd13, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);
        $display("test_month_overflow PASSED");
    endtask

    // Test: month_bcd_invalid (BCD ones digit > 9)
    // BCD invalid means the lower nibble > 9, e.g., 0x1A (26 decimal, lower nibble A)
    task automatic test_month_bcd_invalid();
        reg [7:0] test_val;
        $display("Running test_month_bcd_invalid...");
        init_dut();

        // Test several BCD-invalid values
        // 0x1A: lower nibble 0xA > 9
        test_val = 8'h1A;
        wb_write({16'd2024, test_val, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);

        // 0x0F: lower nibble 0xF > 9
        test_val = 8'h0F;
        wb_write({16'd2024, test_val, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);

        // 0x2B: lower nibble 0xB > 9
        test_val = 8'h2B;
        wb_write({16'd2024, test_val, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);

        // 0x1D: lower nibble 0xD > 9
        test_val = 8'h1D;
        wb_write({16'd2024, test_val, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        check_month(8'd1);

        $display("test_month_bcd_invalid PASSED");
    endtask

    // Test: month validation on every clock cycle (continuous correction)
    task automatic test_month_continuous_validation();
        $display("Running test_month_continuous_validation...");
        init_dut();

        // Write invalid month=0
        wb_write({16'd2024, 8'd0, 8'd15});
        // Let several clocks pass, month should stay corrected to 1
        repeat(5) @(negedge i_clk);
        check_month(8'd1);

        // Write invalid month=13
        wb_write({16'd2024, 8'd13, 8'd15});
        repeat(5) @(negedge i_clk);
        check_month(8'd1);

        // Write BCD invalid month=0x1A
        wb_write({16'd2024, 8'h1A, 8'd15});
        repeat(5) @(negedge i_clk);
        check_month(8'd1);

        // Verify that a valid month (e.g., 12) is NOT corrected
        wb_write({16'd2024, 8'd12, 8'd15});
        repeat(5) @(negedge i_clk);
        check_month(8'd12);

        $display("test_month_continuous_validation PASSED");
    endtask

    // Test: month validation after day pulse
    task automatic test_month_validation_after_ppd();
        $display("Running test_month_validation_after_ppd...");
        init_dut();

        // Set to end of January to roll to February
        wb_write({16'd2024, 8'd1, 8'd31});
        @(negedge i_clk);
        @(negedge i_clk);
        pulse_day();
        // Should now be Feb 1
        check_month(8'd2);

        // Now corrupt month to 0 via write, then pulse day
        wb_write({16'd2024, 8'd0, 8'd15});
        @(negedge i_clk);
        @(negedge i_clk);
        // Month should be corrected to 1 before pulse
        check_month(8'd1);
        pulse_day();
        // After pulse, month should still be valid (day increments)
        check_month(8'd1);

        $display("test_month_validation_after_ppd PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait for reset-like stabilization
        repeat(10) @(negedge i_clk);

        // Run all tests
        test_month_zero();
        test_month_overflow();
        test_month_bcd_invalid();
        test_month_continuous_validation();
        test_month_validation_after_ppd();

        $display("PASS: [REQ_MONTH_VALIDATION]");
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
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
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

    // Helper to extract BCD digits from year field
    // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    // Year is 16 bits: hundreds (bits 15:12), tens (bits 11:8), ones (bits 7:4), unused (bits 3:0)
    function automatic logic [3:0] get_year_ones(input logic [31:0] data);
        return data[7:4];
    endfunction

    function automatic logic [3:0] get_year_tens(input logic [31:0] data);
        return data[11:8];
    endfunction

    function automatic logic [3:0] get_year_hundreds(input logic [31:0] data);
        return data[15:12];
    endfunction

    // Check that a BCD digit is valid (0-9)
    function automatic logic is_bcd_valid(input logic [3:0] digit);
        return (digit <= 4'd9);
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
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait a few cycles for reset/initialization
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: year_ones_invalid
        // Write a year with ones digit > 9 (e.g., 0x00A = 10)
        // Expected: ones digit reset to 0
        // ------------------------------------------------------------
        // Write year=0x00A0, month=0x01, day=0x01
        wb_write({16'h00A0, 8'h01, 8'h01});
        // Read back and check
        wb_read(read_data);
        ones = get_year_ones(read_data);
        if (ones != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_ones_invalid: expected ones=0, got %d", ones); end
        end

        // ------------------------------------------------------------
        // Test 2: year_tens_invalid
        // Write a year with tens digit > 9 (e.g., 0x0B0 = 11)
        // Expected: tens digit reset to 0
        // ------------------------------------------------------------
        wb_write({16'h0B00, 8'h01, 8'h01});
        wb_read(read_data);
        tens = get_year_tens(read_data);
        if (tens != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_tens_invalid: expected tens=0, got %d", tens); end
        end

        // ------------------------------------------------------------
        // Test 3: year_hundreds_invalid
        // Write a year with hundreds digit > 9 (e.g., 0xC00 = 12)
        // Expected: hundreds digit reset to 0
        // ------------------------------------------------------------
        wb_write({16'hC000, 8'h01, 8'h01});
        wb_read(read_data);
        hundreds = get_year_hundreds(read_data);
        if (hundreds != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year_hundreds_invalid: expected hundreds=0, got %d", hundreds); end
        end

        // ------------------------------------------------------------
        // Additional check: multiple invalid digits simultaneously
        // Write year with all three digits invalid (0xFED)
        // Expected: all invalid digits reset to 0
        // ------------------------------------------------------------
        wb_write({16'hFED0, 8'h01, 8'h01});
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected ones=0, got %d", ones); end
        end
        if (tens != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected tens=0, got %d", tens); end
        end
        if (hundreds != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] multi_invalid: expected hundreds=0, got %d", hundreds); end
        end

        // ------------------------------------------------------------
        // Additional check: valid BCD digits should remain unchanged
        // Write year=0x123 (all valid BCD)
        // Expected: no reset
        // ------------------------------------------------------------
        wb_write({16'h1230, 8'h01, 8'h01});
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_ones: expected ones=3, got %d", ones); end
        end
        if (tens != 4'd2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_tens: expected tens=2, got %d", tens); end
        end
        if (hundreds != 4'd1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] valid_hundreds: expected hundreds=1, got %d", hundreds); end
        end

        // ------------------------------------------------------------
        // Additional check: validation happens every clock cycle
        // Write valid year, then write invalid year, check immediately
        // ------------------------------------------------------------
        wb_write({16'h9990, 8'h01, 8'h01});  // all valid 9's
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd9 || tens != 4'd9 || hundreds != 4'd9) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] pre_invalid_check: expected all 9s"); end
        end

        // Now write invalid year
        wb_write({16'hABC0, 8'h01, 8'h01});  // A=10, B=11, C=12 -> all invalid
        wb_read(read_data);
        ones     = get_year_ones(read_data);
        tens     = get_year_tens(read_data);
        hundreds = get_year_hundreds(read_data);
        if (ones != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_ones: expected ones=0, got %d", ones); end
        end
        if (tens != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_tens: expected tens=0, got %d", tens); end
        end
        if (hundreds != 4'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] continuous_hundreds: expected hundreds=0, got %d", hundreds); end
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

    // Helper signals
    reg [31:0] read_data;
    integer    test_num;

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

    // Task: Initialize all signals
    task init_signals();
        i_clk     = 0;
        i_ppd     = 0;
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        i_wb_data = 32'h00000000;
        exp_day   = 6'd1;
        exp_mon   = 5'd1;
        exp_year  = 14'd2024;
        test_num  = 0;
    endtask

    // Task: Apply reset-like state by writing known initial values
    // We write 1/1/2024 as a known starting point
    task init_dut_state();
        // Write day=1, month=1, year=2024
        wb_write(32'h007A_0001, 1'b0, 1'b0, 1'b0); // year=2024 (0x7A4), mon=1, day=1
        exp_day  = 6'd1;
        exp_mon  = 5'd1;
        exp_year = 14'd2024;
    endtask

    // Task: Perform a Wishbone write operation
    // data: 32-bit write data
    // day_dis: if 1, day byte is 0xFF (disabled)
    // mon_dis: if 1, mon byte is 0xFF (disabled)
    // year_dis: if 1, year byte is 0xFF (disabled)
    task wb_write(input [31:0] data,
                  input        day_dis,
                  input        mon_dis,
                  input        year_dis);
        reg [31:0] wdata;
        reg [5:0]  new_day;
        reg [4:0]  new_mon;
        reg [13:0] new_year;
        begin
            wdata = data;

            // Apply disable bytes (0xFF) if requested
            if (day_dis)
                wdata[7:0] = 8'hFF;
            if (mon_dis)
                wdata[15:8] = 8'hFF;
            if (year_dis)
                wdata[31:16] = 16'hFFFF;

            // Drive Wishbone bus
            @(negedge i_clk);
            i_wb_cyc  = 1;
            i_wb_stb  = 1;
            i_wb_we   = 1;
            i_wb_data = wdata;

            // Wait for ack
            @(negedge i_clk);
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end

            // Deassert bus
            i_wb_cyc  = 0;
            i_wb_stb  = 0;
            i_wb_we   = 0;
            i_wb_data = 32'h0;

            // Update expected state
            new_day  = wdata[5:0];
            new_mon  = wdata[12:8];
            new_year = wdata[29:16];

            if (!day_dis)
                exp_day = new_day;
            if (!mon_dis)
                exp_mon = new_mon;
            if (!year_dis)
                exp_year = new_year;

            @(negedge i_clk);
        end
    endtask

    // Task: Perform a Wishbone read operation and return data
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we  = 0;

            // Wait for ack
            @(negedge i_clk);
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end

            data = o_wb_data;

            // Deassert bus
            i_wb_cyc = 0;
            i_wb_stb = 0;

            @(negedge i_clk);
        end
    endtask

    // Task: Check that DUT output matches expected state
    task check_state(input [5:0]  check_day,
                     input [4:0]  check_mon,
                     input [13:0] check_year,
                     input [31:0] test_id);
        reg [31:0] rd;
        begin
            wb_read(rd);

            if (rd[5:0] !== check_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Day mismatch. Expected %0d, got %0d",
                       test_id, check_day, rd[5:0]); end
            end

            if (rd[12:8] !== check_mon) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Month mismatch. Expected %0d, got %0d",
                       test_id, check_mon, rd[12:8]); end
            end

            if (rd[29:16] !== check_year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Year mismatch. Expected %0d, got %0d",
                       test_id, check_year, rd[29:16]); end
            end
        end
    endtask

    // Task: Verify o_wb_stall is always 0
    task check_stall();
        begin
            if (o_wb_stall !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] o_wb_stall is not 0"); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        init_signals();

        // Wait a few clocks for stability
        repeat(5) @(posedge i_clk);

        // Initialize DUT to known state
        init_dut_state();

        // Verify initial state
        test_num = 0;
        check_state(exp_day, exp_mon, exp_year, test_num);
        check_stall();

        // =============================================
        // Test 1: write_day
        // =============================================
        test_num = 1;
        wb_write({16'h07A4, 8'h01, 8'h0F}, 1'b0, 1'b1, 1'b1); // day=15, mon=0xFF, year=0xFFFF
        check_state(6'd15, exp_mon, exp_year, test_num);
        $display("Test %0d (write_day) PASSED", test_num);

        // =============================================
        // Test 2: write_month
        // =============================================
        test_num = 2;
        wb_write({16'hFFFF, 8'h06, 8'hFF}, 1'b1, 1'b0, 1'b1); // day=0xFF, mon=6, year=0xFFFF
        check_state(exp_day, 5'd6, exp_year, test_num);
        $display("Test %0d (write_month) PASSED", test_num);

        // =============================================
        // Test 3: write_year
        // =============================================
        test_num = 3;
        wb_write({16'h07D0, 8'hFF, 8'hFF}, 1'b1, 1'b1, 1'b0); // day=0xFF, mon=0xFF, year=2000
        check_state(exp_day, exp_mon, 14'd2000, test_num);
        $display("Test %0d (write_year) PASSED", test_num);

        // =============================================
        // Test 4: write_day_disabled
        // =============================================
        test_num = 4;
        // Current: day=15, mon=6, year=2000
        wb_write({16'h07E0, 8'h0C, 8'h1F}, 1'b1, 1'b0, 1'b0); // day=0xFF (disabled), mon=12, year=2016
        check_state(exp_day, 5'd12, 14'd2016, test_num);
        $display("Test %0d (write_day_disabled) PASSED", test_num);

        // =============================================
        // Test 5: write_month_disabled
        // =============================================
        test_num = 5;
        // Current: day=15, mon=12, year=2016
        wb_write({16'h07E4, 8'hFF, 8'h01}, 1'b0, 1'b1, 1'b0); // day=1, mon=0xFF (disabled), year=2020
        check_state(6'd1, exp_mon, 14'd2020, test_num);
        $display("Test %0d (write_month_disabled) PASSED", test_num);

        // =============================================
        // Test 6: write_year_disabled
        // =============================================
        test_num = 6;
        // Current: day=1, mon=12, year=2020
        wb_write({16'hFFFF, 8'h02, 8'h1C}, 1'b0, 1'b0, 1'b1); // day=28, mon=2, year=0xFFFF (disabled)
        check_state(6'd28, 5'd2, exp_year, test_num);
        $display("Test %0d (write_year_disabled) PASSED", test_num);

        // =============================================
        // Test 7: write_all_disabled
        // =============================================
        test_num = 7;
        // Current: day=28, mon=2, year=2020
        wb_write({16'hFFFF, 8'hFF, 8'hFF}, 1'b1, 1'b1, 1'b1); // all bytes 0xFF
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (write_all_disabled) PASSED", test_num);

        // =============================================
        // Test 8: write_all_fields simultaneously
        // =============================================
        test_num = 8;
        wb_write({16'h07E8, 8'h0A, 8'h05}, 1'b0, 1'b0, 1'b0); // day=5, mon=10, year=2024
        check_state(6'd5, 5'd10, 14'd2024, test_num);
        $display("Test %0d (write_all_fields) PASSED", test_num);

        // =============================================
        // Test 9: Boundary values - day=31, mon=12, year=4095
        // =============================================
        test_num = 9;
        wb_write({16'h0FFF, 8'h0C, 8'h1F}, 1'b0, 1'b0, 1'b0); // day=31, mon=12, year=4095
        check_state(6'd31, 5'd12, 14'd4095, test_num);
        $display("Test %0d (boundary_max_values) PASSED", test_num);

        // =============================================
        // Test 10: Boundary values - day=1, mon=1, year=0
        // =============================================
        test_num = 10;
        wb_write({16'h0000, 8'h01, 8'h01}, 1'b0, 1'b0, 1'b0); // day=1, mon=1, year=0
        check_state(6'd1, 5'd1, 14'd0, test_num);
        $display("Test %0d (boundary_min_values) PASSED", test_num);

        // =============================================
        // Test 11: Verify o_wb_ack timing and handshake
        // =============================================
        test_num = 11;
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we  = 1;
        i_wb_data = {16'h07E4, 8'h03, 8'h0A}; // year=2020, mon=3, day=10

        @(negedge i_clk);
        // Check that ack is asserted within reasonable time
        if (o_wb_ack !== 1'b1) begin
            // Wait one more cycle
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: o_wb_ack not asserted within 2 cycles", test_num); end
            end
        end

        // Deassert
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we  = 0;
        @(negedge i_clk);

        // Verify write took effect
        exp_day  = 6'd10;
        exp_mon  = 5'd3;
        exp_year = 14'd2020;
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (ack_handshake) PASSED", test_num);

        // =============================================
        // Test 12: Read operation does not modify state
        // =============================================
        test_num = 12;
        wb_read(read_data);
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (read_preserves_state) PASSED", test_num);

        // =============================================
        // Test 13: Partial byte disable combinations
        // =============================================
        test_num = 13;
        // Current: day=10, mon=3, year=2020
        // Disable day and year, only update month
        wb_write({16'hFFFF, 8'h07, 8'hFF}, 1'b1, 1'b0, 1'b1); // day=0xFF, mon=7, year=0xFFFF
        check_state(exp_day, 5'd7, exp_year, test_num);
        $display("Test %0d (partial_disable_day_year) PASSED", test_num);

        // =============================================
        // Test 14: Disable month and year, only update day
        // =============================================
        test_num = 14;
        wb_write({16'hFFFF, 8'hFF, 8'h14}, 1'b0, 1'b1, 1'b1); // day=20, mon=0xFF, year=0xFFFF
        check_state(6'd20, exp_mon, exp_year, test_num);
        $display("Test %0d (partial_disable_mon_year) PASSED", test_num);

        // =============================================
        // Test 15: Disable day and month, only update year
        // =============================================
        test_num = 15;
        wb_write({16'h07D4, 8'hFF, 8'hFF}, 1'b1, 1'b1, 1'b0); // day=0xFF, mon=0xFF, year=2004
        check_state(exp_day, exp_mon, 14'd2004, test_num);
        $display("Test %0d (partial_disable_day_mon) PASSED", test_num);

        // =============================================
        // Test 16: Verify that 0xFF in non-disabled context writes 0x3F/0x1F/0x3FFF
        // =============================================
        test_num = 16;
        // Write day=0x3F (max 6-bit), mon=0x1F (max 5-bit), year=0x3FFF (max 14-bit)
        wb_write({16'h3FFF, 8'h1F, 8'h3F}, 1'b0, 1'b0, 1'b0);
        check_state(6'h3F, 5'h1F, 14'h3FFF, test_num);
        $display("Test %0d (max_bit_widths) PASSED", test_num);

        // =============================================
        // Test 17: Verify that writes with cyc but no stb are ignored
        // =============================================
        test_num = 17;
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 0;
        i_wb_we   = 1;
        i_wb_data = {16'h0001, 8'h01, 8'h01}; // bogus data
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_data = 32'h0;
        @(negedge i_clk);

        // State should be unchanged
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (cyc_no_stb_ignored) PASSED", test_num);

        // =============================================
        // Test 18: Verify that writes with stb but no cyc are ignored
        // =============================================
        test_num = 18;
        @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        i_wb_data = {16'h0001, 8'h01, 8'h01}; // bogus data
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_stb  = 0;
        i_wb_data = 32'h0;
        @(negedge i_clk);

        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (stb_no_cyc_ignored) PASSED", test_num);

        // =============================================
        // Test 19: Verify that writes with we=0 are treated as reads
        // =============================================
        test_num = 19;
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 0;
        i_wb_data = {16'h0001, 8'h01, 8'h01}; // bogus data
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_data = 32'h0;
        @(negedge i_clk);

        // State should be unchanged (read, not write)
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (we_0_treated_as_read) PASSED", test_num);

        // =============================================
        // Test 20: Consecutive writes without gaps
        // =============================================
        test_num = 20;
        wb_write({16'h07E0, 8'h05, 8'h0A}, 1'b0, 1'b0, 1'b0); // year=2016, mon=5, day=10
        check_state(6'd10, 5'd5, 14'd2016, test_num);

        wb_write({16'h07E1, 8'h06, 8'h0B}, 1'b0, 1'b0, 1'b0); // year=2017, mon=6, day=11
        check_state(6'd11, 5'd6, 14'd2017, test_num);

        wb_write({16'h07E2, 8'h07, 8'h0C}, 1'b0, 1'b0, 1'b0); // year=2018, mon=7, day=12
        check_state(6'd12, 5'd7, 14'd2018, test_num);
        $display("Test %0d (consecutive_writes) PASSED", test_num);

        // =============================================
        // Test 21: Leap year write and verify
        // =============================================
        test_num = 21;
        // Write Feb 29, 2024 (leap year)
        wb_write({16'h07E8, 8'h02, 8'h1D}, 1'b0, 1'b0, 1'b0); // year=2024, mon=2, day=29
        check_state(6'd29, 5'd2, 14'd2024, test_num);
        $display("Test %0d (leap_year_feb29) PASSED", test_num);

        // =============================================
        // Test 22: Non-leap year Feb 28 write
        // =============================================
        test_num = 22;
        wb_write({16'h07E3, 8'h02, 8'h1C}, 1'b0, 1'b0, 1'b0); // year=2019, mon=2, day=28
        check_state(6'd28, 5'd2, 14'd2019, test_num);
        $display("Test %0d (non_leap_year_feb28) PASSED", test_num);

        // =============================================
        // Test 23: Verify o_wb_stall remains 0 throughout
        // =============================================
        test_num = 23;
        check_stall();
        $display("Test %0d (stall_always_zero) PASSED", test_num);

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_WISHBONE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WISHBONE_READ =====
module tb_REQ_WISHBONE_READ;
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

    // Expected date tracking
    logic [15:0] exp_year;
    logic [3:0]  exp_mon;
    logic [4:0]  exp_day;

    // Helper function to compute expected o_wb_data
    function automatic logic [31:0] expected_wb_data(
        input [15:0] year,
        input [3:0]  mon,
        input [4:0]  day
    );
        // Format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}
        // r_year is 16 bits, r_mon is 4 bits, r_day is 5 bits
        expected_wb_data = {2'b00, year, 3'b000, mon, 2'b00, day};
    endfunction

    // Task to perform a Wishbone read cycle
    task automatic wb_read(
        output logic [31:0] data,
        output logic        ack
    );
        // Drive control signals
        @(negedge i_clk);  // avoid race with DUT sampling
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait for ack
        @(posedge i_clk);
        // Sample ack and data at the end of the cycle
        ack  = o_wb_ack;
        data = o_wb_data;

        // Deassert control signals
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to write date via Wishbone (for initialization)
    task automatic wb_write(
        input [15:0] year,
        input [3:0]  mon,
        input [4:0]  day
    );
        logic [31:0] wdata;
        wdata = expected_wb_data(year, mon, day);

        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = wdata;

        // Wait for ack
        @(posedge i_clk);
        // Wait one more cycle for ack to be sampled
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
    endtask

    // Task to advance days using i_ppd
    task automatic advance_days(int count);
        for (int i = 0; i < count; i++) begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
        end
    endtask

    // Task to update expected date after one day advance
    task automatic update_expected_date();
        logic is_leap;
        logic [4:0] last_day;

        // Leap year calculation
        is_leap = 1'b0;
        if ((exp_year % 4) == 0) begin
            if ((exp_year % 100) == 0) begin
                if ((exp_year % 400) == 0)
                    is_leap = 1'b1;
            end else begin
                is_leap = 1'b1;
            end
        end

        // Determine last day of current month
        case (exp_mon)
            4'd1, 4'd3, 4'd5, 4'd7, 4'd8, 4'd10, 4'd12: last_day = 5'd31;
            4'd4, 4'd6, 4'd9, 4'd11:                        last_day = 5'd30;
            4'd2: begin
                if (is_leap)
                    last_day = 5'd29;
                else
                    last_day = 5'd28;
            end
            default: last_day = 5'd31; // should not happen
        endcase

        if (exp_day == last_day) begin
            exp_day = 5'd1;
            if (exp_mon == 4'd12) begin
                exp_mon  = 4'd1;
                exp_year = exp_year + 16'd1;
            end else begin
                exp_mon = exp_mon + 4'd1;
            end
        end else begin
            exp_day = exp_day + 5'd1;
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

        // Wait for reset to settle (no explicit reset in DUT, but let it stabilize)
        repeat(5) @(posedge i_clk);

        // Initialize DUT to a known date: 2024-02-28 (leap year test)
        exp_year = 16'd2024;
        exp_mon  = 4'd2;
        exp_day  = 5'd28;
        wb_write(exp_year, exp_mon, exp_day);

        // Test 1: Read operation returns correct packed format
        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            // Check ack asserted
            if (ack !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted"); end

            // Check data format
            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day)); end
        end

        // Test 2: Verify o_wb_stall is always deasserted
        begin
            if (o_wb_stall !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not deasserted"); end
        end

        // Test 3: Read after date change (advance one day to Feb 29)
        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            if (ack !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after date change"); end

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after date change. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day)); end
        end

        // Test 4: Read after month rollover (Feb 29 -> Mar 1)
        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            if (ack !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after month rollover"); end

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after month rollover. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day)); end
        end

        // Test 5: Read after year rollover (set to 2024-12-31, advance to 2025-01-01)
        exp_year = 16'd2024;
        exp_mon  = 4'd12;
        exp_day  = 5'd31;
        wb_write(exp_year, exp_mon, exp_day);

        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            if (ack !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after year rollover"); end

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after year rollover. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day)); end
        end

        // Test 6: Verify no stall during back-to-back reads
        begin
            logic [31:0] rd_data1, rd_data2;
            logic        ack1, ack2;

            wb_read(rd_data1, ack1);
            wb_read(rd_data2, ack2);

            if (ack1 !== 1'b1 || ack2 !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Back-to-back read ack not asserted"); end

            if (rd_data1 !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] First back-to-back read data mismatch"); end

            if (rd_data2 !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Second back-to-back read data mismatch"); end
        end

        // Test 7: Read with cyc but no stb should not ack
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;

            @(posedge i_clk);
            if (o_wb_ack !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack asserted without stb"); end

            @(negedge i_clk);
            i_wb_cyc = 1'b0;
        end

        // Test 8: Read with stb but no cyc should not ack
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;

            @(posedge i_clk);
            if (o_wb_ack !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack asserted without cyc"); end

            @(negedge i_clk);
            i_wb_stb = 1'b0;
        end

        // Test 9: Read during write operation (we=1) - should still output data
        // but we are testing read behavior; spec says o_wb_data presents current date
        begin
            logic [31:0] rd_data;
            logic        ack;

            // Do a normal read first to confirm current state
            wb_read(rd_data, ack);
            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Pre-check read data mismatch"); end

            // Now perform a write and check that o_wb_data still reflects current date
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = expected_wb_data(16'd2030, 4'd6, 5'd15);

            @(posedge i_clk);
            // During write, o_wb_data should still show current date (not the write data)
            if (o_wb_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_data does not show current date during write. Got %h, expected %h",
                       o_wb_data, expected_wb_data(exp_year, exp_mon, exp_day)); end

            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
        end

        // Test 10: Verify o_wb_stall is always 0 under various conditions
        begin
            // Check during idle
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during idle"); end

            // Check during read cycle
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during read cycle"); end
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;

            // Check during write cycle
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during write cycle"); end
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
        end

        // All tests passed
        $display("PASS: [REQ_WISHBONE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_YEAR_INCREMENT u_REQ_YEAR_INCREMENT();
    tb_REQ_LAST_DAY_OF_MONTH u_REQ_LAST_DAY_OF_MONTH();
    tb_REQ_LAST_DAY_OF_YEAR u_REQ_LAST_DAY_OF_YEAR();
    tb_REQ_LEAP_YEAR_CALCULATION u_REQ_LEAP_YEAR_CALCULATION();
    tb_REQ_DAY_VALIDATION u_REQ_DAY_VALIDATION();
    tb_REQ_MONTH_VALIDATION u_REQ_MONTH_VALIDATION();
    tb_REQ_YEAR_BCD_VALIDATION u_REQ_YEAR_BCD_VALIDATION();
    tb_REQ_WISHBONE_WRITE u_REQ_WISHBONE_WRITE();
    tb_REQ_WISHBONE_READ u_REQ_WISHBONE_READ();

    initial begin
        wait (u_REQ_YEAR_INCREMENT.__req_done && u_REQ_LAST_DAY_OF_MONTH.__req_done && u_REQ_LAST_DAY_OF_YEAR.__req_done && u_REQ_LEAP_YEAR_CALCULATION.__req_done && u_REQ_DAY_VALIDATION.__req_done && u_REQ_MONTH_VALIDATION.__req_done && u_REQ_YEAR_BCD_VALIDATION.__req_done && u_REQ_WISHBONE_WRITE.__req_done && u_REQ_WISHBONE_READ.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
