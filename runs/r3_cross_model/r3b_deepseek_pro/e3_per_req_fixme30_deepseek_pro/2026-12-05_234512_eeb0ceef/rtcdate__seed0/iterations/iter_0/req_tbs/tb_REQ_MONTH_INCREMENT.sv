`timescale 1ns / 1ps

module tb_REQ_MONTH_INCREMENT;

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

    // Testbench state
    reg [7:0]   expected_day;
    reg [7:0]   expected_mon;
    reg [15:0]  expected_year;

    // Helper signals
    integer     test_num;
    integer     i;
    reg [7:0]   mon_ones;
    reg [7:0]   mon_tens;

    // Instantiate DUT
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

    // Task: Initialize DUT to a known state via Wishbone writes
    task automatic wb_write;
        input [15:0] year;
        input [7:0]  mon;
        input [7:0]  day;
        begin
            // Write year (bits 31:16)
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {year, 16'h0000};
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;

            // Write month (bits 15:8)
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {16'h0000, mon, 8'h00};
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;

            // Write day (bits 7:0)
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {24'h000000, day};
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;

            // Update expected values
            expected_year = year;
            expected_mon  = mon;
            expected_day  = day;
        end
    endtask

    // Task: Apply a single i_ppd pulse and update expected state
    task automatic pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;

            // Update expected date based on current expected state
            // Determine last day of month for expected month/year
            reg [7:0] last_day;
            reg       is_leap;
            reg [15:0] yr;
            yr = expected_year;

            // Leap year calculation
            is_leap = ((yr % 4) == 0) ? (((yr % 100) == 0) ? (((yr % 400) == 0) ? 1'b1 : 1'b0) : 1'b1) : 1'b0;

            // Determine last day of expected month
            case (expected_mon)
                8'h01, 8'h03, 8'h05, 8'h07, 8'h08, 8'h10, 8'h12: last_day = 8'h31;
                8'h04, 8'h06, 8'h09, 8'h11:                         last_day = 8'h30;
                8'h02: begin
                    if (is_leap)
                        last_day = 8'h29;
                    else
                        last_day = 8'h28;
                end
                default: last_day = 8'h31; // Should not happen
            endcase

            // Update expected day, month, year
            if (expected_day == last_day) begin
                expected_day = 8'h01;
                if (expected_mon == 8'h12) begin
                    expected_mon  = 8'h01;
                    expected_year = expected_year + 16'h1;
                end else begin
                    // Increment month (BCD)
                    mon_ones = expected_mon[3:0];
                    mon_tens = expected_mon[7:4];
                    if (mon_ones == 4'h9) begin
                        mon_ones = 4'h0;
                        mon_tens = mon_tens + 4'h1;
                    end else begin
                        mon_ones = mon_ones + 4'h1;
                    end
                    expected_mon = {mon_tens, mon_ones};
                end
            end else begin
                // Increment day (BCD)
                reg [3:0] day_ones;
                reg [3:0] day_tens;
                day_ones = expected_day[3:0];
                day_tens = expected_day[7:4];
                if (day_ones == 4'h9) begin
                    day_ones = 4'h0;
                    day_tens = day_tens + 4'h1;
                end else begin
                    day_ones = day_ones + 4'h1;
                end
                expected_day = {day_tens, day_ones};
            end
        end
    endtask

    // Task: Read back DUT date via Wishbone and check against expected
    task automatic check_date;
        input string context;
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [7:0]  read_mon;
        reg [7:0]  read_day;
        begin
            // Perform a read cycle (any read returns full date on o_wb_data)
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;

            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];

            if (read_year !== expected_year) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Year mismatch. Expected %h, got %h", context, expected_year, read_year);
            end
            if (read_mon !== expected_mon) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Month mismatch. Expected %h, got %h", context, expected_mon, read_mon);
            end
            if (read_day !== expected_day) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Day mismatch. Expected %h, got %h", context, expected_day, read_day);
            end
        end
    endtask

    // Task: Set date and verify initial state
    task automatic set_and_check;
        input [15:0] year;
        input [7:0]  mon;
        input [7:0]  day;
        input string  context;
        begin
            wb_write(year, mon, day);
            check_date(context);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h00000000;

        expected_day  = 8'h01;
        expected_mon  = 8'h01;
        expected_year = 16'h2000;

        // Wait for a few clocks to ensure DUT is out of any initial unknown state
        repeat(5) @(negedge i_clk);

        $display("=== REQ_MONTH_INCREMENT: Starting tests ===");

        // --------------------------------------------------------
        // Test 1: Month increment (ones digit not 9)
        // Set date to Jan 31, 2023. One pulse -> Feb 1, 2023
        // --------------------------------------------------------
        $display("Test 1: Basic month increment (Jan 31 -> Feb 1)");
        set_and_check(16'h2023, 8'h01, 8'h31, "Test1 initial");
        pulse_ppd();
        check_date("Test1 after ppd");

        // --------------------------------------------------------
        // Test 2: Month increment with tens digit increment
        // Set date to Sep 30, 2023 (month 09). One pulse -> Oct 1 (month 10)
        // --------------------------------------------------------
        $display("Test 2: Month tens increment (Sep 30 -> Oct 1)");
        set_and_check(16'h2023, 8'h09, 8'h30, "Test2 initial");
        pulse_ppd();
        check_date("Test2 after ppd");

        // --------------------------------------------------------
        // Test 3: Month increment from 10 to 11 (tens stays, ones wraps)
        // Set date to Oct 31, 2023 (month 10). One pulse -> Nov 1 (month 11)
        // --------------------------------------------------------
        $display("Test 3: Month 10 -> 11 (Oct 31 -> Nov 1)");
        set_and_check(16'h2023, 8'h10, 8'h31, "Test3 initial");
        pulse_ppd();
        check_date("Test3 after ppd");

        // --------------------------------------------------------
        // Test 4: Month increment from 11 to 12
        // Set date to Nov 30, 2023 (month 11). One pulse -> Dec 1 (month 12)
        // --------------------------------------------------------
        $display("Test 4: Month 11 -> 12 (Nov 30 -> Dec 1)");
        set_and_check(16'h2023, 8'h11, 8'h30, "Test4 initial");
        pulse_ppd();
        check_date("Test4 after ppd");

        // --------------------------------------------------------
        // Test 5: Year end reset (Dec 31 -> Jan 1, year increments)
        // Set date to Dec 31, 2023. One pulse -> Jan 1, 2024
        // --------------------------------------------------------
        $display("Test 5: Year end reset (Dec 31, 2023 -> Jan 1, 2024)");
        set_and_check(16'h2023, 8'h12, 8'h31, "Test5 initial");
        pulse_ppd();
        check_date("Test5 after ppd");

        // --------------------------------------------------------
        // Test 6: Month increment across leap year February
        // Set date to Feb 28, 2024 (leap year). One pulse -> Feb 29
        // Another pulse -> Mar 1
        // --------------------------------------------------------
        $display("Test 6: Leap year Feb increment (Feb 28 -> Feb 29 -> Mar 1)");
        set_and_check(16'h2024, 8'h02, 8'h28, "Test6 initial");
        pulse_ppd();
        check_date("Test6 after first ppd (Feb 29)");
        pulse_ppd();
        check_date("Test6 after second ppd (Mar 1)");

        // --------------------------------------------------------
        // Test 7: Non-leap year February
        // Set date to Feb 28, 2023. One pulse -> Mar 1
        // --------------------------------------------------------
        $display("Test 7: Non-leap year Feb increment (Feb 28 -> Mar 1)");
        set_and_check(16'h2023, 8'h02, 8'h28, "Test7 initial");
        pulse_ppd();
        check_date("Test7 after ppd");

        // --------------------------------------------------------
        // Test 8: Month increment from 19 to 20 (BCD tens wrap)
        // Note: Month 19 is invalid in real calendar but BCD logic should handle it.
        // We test the BCD increment logic: 0x19 -> 0x20
        // --------------------------------------------------------
        $display("Test 8: BCD month increment 0x19 -> 0x20");
        // Set month to 0x19, day to last day of that "month" (we use 31)
        // We need to set a day that the DUT considers last day of month.
        // The DUT uses a case for months 1-12, default is 31 days.
        // Month 0x19 will fall into default -> 31 days.
        set_and_check(16'h2023, 8'h19, 8'h31, "Test8 initial");
        pulse_ppd();
        check_date("Test8 after ppd");

        // --------------------------------------------------------
        // Test 9: Month increment from 29 to 30
        // --------------------------------------------------------
        $display("Test 9: BCD month increment 0x29 -> 0x30");
        set_and_check(16'h2023, 8'h29, 8'h31, "Test9 initial");
        pulse_ppd();
        check_date("Test9 after ppd");

        // --------------------------------------------------------
        // Test 10: Month increment from 09 to 10 (already covered in Test 2, but explicit)
        // --------------------------------------------------------
        $display("Test 10: BCD month increment 0x09 -> 0x10 (re-verify)");
        set_and_check(16'h2023, 8'h09, 8'h30, "Test10 initial");
        pulse_ppd();
        check_date("Test10 after ppd");

        // --------------------------------------------------------
        // Test 11: Year end with leap year transition
        // Dec 31, 2024 -> Jan 1, 2025
        // --------------------------------------------------------
        $display("Test 11: Year end leap year (Dec 31, 2024 -> Jan 1, 2025)");
        set_and_check(16'h2024, 8'h12, 8'h31, "Test11 initial");
        pulse_ppd();
        check_date("Test11 after ppd");

        // --------------------------------------------------------
        // Test 12: Multiple consecutive month increments
        // Start Jan 31, pulse 12 times to go through all months
        // --------------------------------------------------------
        $display("Test 12: Full year traversal via month ends");
        set_and_check(16'h2023, 8'h01, 8'h31, "Test12 initial");
        // Jan 31 -> Feb 1
        pulse_ppd();
        check_date("Test12 after Jan");
        // Set to Feb 28 manually for non-leap year
        wb_write(16'h2023, 8'h02, 8'h28);
        expected_day = 8'h28; expected_mon = 8'h02; expected_year = 16'h2023;
        pulse_ppd(); // -> Mar 1
        check_date("Test12 after Feb");
        // Set to Mar 31
        wb_write(16'h2023, 8'h03, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h03; expected_year = 16'h2023;
        pulse_ppd(); // -> Apr 1
        check_date("Test12 after Mar");
        // Set to Apr 30
        wb_write(16'h2023, 8'h04, 8'h30);
        expected_day = 8'h30; expected_mon = 8'h04; expected_year = 16'h2023;
        pulse_ppd(); // -> May 1
        check_date("Test12 after Apr");
        // Set to May 31
        wb_write(16'h2023, 8'h05, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h05; expected_year = 16'h2023;
        pulse_ppd(); // -> Jun 1
        check_date("Test12 after May");
        // Set to Jun 30
        wb_write(16'h2023, 8'h06, 8'h30);
        expected_day = 8'h30; expected_mon = 8'h06; expected_year = 16'h2023;
        pulse_ppd(); // -> Jul 1
        check_date("Test12 after Jun");
        // Set to Jul 31
        wb_write(16'h2023, 8'h07, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h07; expected_year = 16'h2023;
        pulse_ppd(); // -> Aug 1
        check_date("Test12 after Jul");
        // Set to Aug 31
        wb_write(16'h2023, 8'h08, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h08; expected_year = 16'h2023;
        pulse_ppd(); // -> Sep 1
        check_date("Test12 after Aug");
        // Set to Sep 30
        wb_write(16'h2023, 8'h09, 8'h30);
        expected_day = 8'h30; expected_mon = 8'h09; expected_year = 16'h2023;
        pulse_ppd(); // -> Oct 1
        check_date("Test12 after Sep");
        // Set to Oct 31
        wb_write(16'h2023, 8'h10, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h10; expected_year = 16'h2023;
        pulse_ppd(); // -> Nov 1
        check_date("Test12 after Oct");
        // Set to Nov 30
        wb_write(16'h2023, 8'h11, 8'h30);
        expected_day = 8'h30; expected_mon = 8'h11; expected_year = 16'h2023;
        pulse_ppd(); // -> Dec 1
        check_date("Test12 after Nov");
        // Set to Dec 31
        wb_write(16'h2023, 8'h12, 8'h31);
        expected_day = 8'h31; expected_mon = 8'h12; expected_year = 16'h2023;
        pulse_ppd(); // -> Jan 1, 2024
        check_date("Test12 after Dec");

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

endmodule
