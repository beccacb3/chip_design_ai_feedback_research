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
    reg [255:0] context_str;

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
            // Write year, month, day in one 32-bit word
            // Format: o_wb_data = {year[15:0], mon[7:0], day[7:0]}
            i_wb_data = {year[15:0], mon[7:0], day[7:0]};
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            @(posedge i_clk);
            // Wait for ack
            while (!o_wb_ack) @(posedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(posedge i_clk);
            // Update expected state
            expected_year = year;
            expected_mon  = mon;
            expected_day  = day;
        end
    endtask

    // Task: Send one i_ppd pulse and update expected date
    task automatic send_ppd;
        begin
            // Pulse i_ppd for one clock cycle
            @(posedge i_clk);
            i_ppd = 1'b1;
            @(posedge i_clk);
            i_ppd = 1'b0;

            // Update expected date based on current expected state
            update_expected_date();
        end
    endtask

    // Task: Update expected date after a day increment
    task automatic update_expected_date;
        reg is_leap;
        reg [7:0] last_day;
        begin
            // Determine if expected_year is a leap year
            is_leap = is_leap_year(expected_year);

            // Determine last day of expected month
            last_day = days_in_month(expected_mon, is_leap);

            // Check if it's the last day of the month
            if (expected_day == last_day) begin
                expected_day = 8'd1;
                if (expected_mon == 8'h12) begin
                    // December: roll to January, increment year
                    expected_mon  = 8'h01;
                    expected_year = expected_year + 16'd1;
                end else begin
                    // Normal month increment with BCD handling
                    expected_mon = bcd_increment(expected_mon);
                end
            end else begin
                // Normal day increment with BCD handling
                expected_day = bcd_increment(expected_day);
            end
        end
    endtask

    // Function: Check if year is leap year
    function automatic is_leap_year;
        input [15:0] year;
        reg [15:0] yr;
        begin
            yr = year;
            if ((yr % 400) == 0)
                is_leap_year = 1'b1;
            else if ((yr % 100) == 0)
                is_leap_year = 1'b0;
            else if ((yr % 4) == 0)
                is_leap_year = 1'b1;
            else
                is_leap_year = 1'b0;
        end
    endfunction

    // Function: Return number of days in a given month
    function automatic [7:0] days_in_month;
        input [7:0] mon;
        input       leap;
        begin
            case (mon)
                8'h01: days_in_month = 8'd31;
                8'h02: days_in_month = leap ? 8'd29 : 8'd28;
                8'h03: days_in_month = 8'd31;
                8'h04: days_in_month = 8'd30;
                8'h05: days_in_month = 8'd31;
                8'h06: days_in_month = 8'd30;
                8'h07: days_in_month = 8'd31;
                8'h08: days_in_month = 8'd31;
                8'h09: days_in_month = 8'd30;
                8'h10: days_in_month = 8'd31;
                8'h11: days_in_month = 8'd30;
                8'h12: days_in_month = 8'd31;
                default: days_in_month = 8'd31;
            endcase
        end
    endfunction

    // Function: BCD increment (handles values 0x01-0x31 for days, 0x01-0x12 for months)
    function automatic [7:0] bcd_increment;
        input [7:0] val;
        reg [3:0] ones;
        reg [3:0] tens;
        begin
            ones = val[3:0];
            tens = val[7:4];
            if (ones == 4'd9) begin
                ones = 4'd0;
                tens = tens + 4'd1;
            end else begin
                ones = ones + 4'd1;
            end
            bcd_increment = {tens, ones};
        end
    endfunction

    // Task: Read back date from DUT and compare with expected
    task automatic check_date;
        input [255:0] context;
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [7:0]  read_mon;
        reg [7:0]  read_day;
        begin
            // Perform Wishbone read
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(posedge i_clk);

            // Extract fields
            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];

            // Check year
            if (read_year !== expected_year) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Year mismatch. Expected 0x%04h, got 0x%04h",
                       context, expected_year, read_year);
            end

            // Check month
            if (read_mon !== expected_mon) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Month mismatch. Expected 0x%02h, got 0x%02h",
                       context, expected_mon, read_mon);
            end

            // Check day
            if (read_day !== expected_day) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Day mismatch. Expected 0x%02h, got 0x%02h",
                       context, expected_day, read_day);
            end
        end
    endtask

    // Task: Verify month BCD format after increment
    task automatic verify_month_bcd;
        input [7:0] mon_val;
        input [255:0] context;
        begin
            mon_ones = mon_val[3:0];
            mon_tens = mon_val[7:4];
            if (mon_ones > 4'd9) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Month ones digit > 9 (0x%02h)", context, mon_val);
            end
            if (mon_tens > 4'd1) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Month tens digit > 1 (0x%02h)", context, mon_val);
            end
            if (mon_tens == 4'd1 && mon_ones > 4'd2) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %s: Month > 12 (0x%02h)", context, mon_val);
            end
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        test_num = 0;

        // Wait for a few clock cycles to let DUT settle
        repeat(5) @(posedge i_clk);

        // --------------------------------------------------------
        // Test 1: Month increment (ones digit not 9)
        // Set date to Jan 31, 2023 (non-leap year)
        // After one PPD, month should become 0x02 (Feb)
        // --------------------------------------------------------
        test_num = 1;
        $display("Test %0d: Basic month increment (Jan -> Feb)", test_num);
        wb_write(16'h2023, 8'h01, 8'h31);  // Jan 31, 2023
        context_str = "Test 1 initial";
        check_date(context_str);
        send_ppd();  // Should become Feb 1
        context_str = "Test 1 after PPD";
        check_date(context_str);
        context_str = "Test 1";
        verify_month_bcd(expected_mon, context_str);

        // --------------------------------------------------------
        // Test 2: Month increment with ones digit = 9 (Sep -> Oct)
        // Set date to Sep 30, 2023
        // After one PPD, month should become 0x10 (Oct)
        // --------------------------------------------------------
        test_num = 2;
        $display("Test %0d: Month tens increment (Sep -> Oct)", test_num);
        wb_write(16'h2023, 8'h09, 8'h30);  // Sep 30, 2023
        context_str = "Test 2 initial";
        check_date(context_str);
        send_ppd();  // Should become Oct 1
        context_str = "Test 2 after PPD";
        check_date(context_str);
        context_str = "Test 2";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h10) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 2: Expected month 0x10, got 0x%02h", expected_mon);
        end

        // --------------------------------------------------------
        // Test 3: Year end reset (Dec -> Jan)
        // Set date to Dec 31, 2023
        // After one PPD, month should become 0x01, year 2024
        // --------------------------------------------------------
        test_num = 3;
        $display("Test %0d: Year end reset (Dec -> Jan)", test_num);
        wb_write(16'h2023, 8'h12, 8'h31);  // Dec 31, 2023
        context_str = "Test 3 initial";
        check_date(context_str);
        send_ppd();  // Should become Jan 1, 2024
        context_str = "Test 3 after PPD";
        check_date(context_str);
        context_str = "Test 3";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 3: Expected month 0x01, got 0x%02h", expected_mon);
        end
        if (expected_year !== 16'h2024) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 3: Expected year 0x2024, got 0x%04h", expected_year);
        end

        // --------------------------------------------------------
        // Test 4: Multiple month increments through BCD boundaries
        // Start from Jan 31, 2023, advance through all months
        // --------------------------------------------------------
        test_num = 4;
        $display("Test %0d: Full year traversal checking month BCD", test_num);
        wb_write(16'h2023, 8'h01, 8'h31);  // Jan 31, 2023
        context_str = "Test 4 initial";
        check_date(context_str);

        // Advance through 12 months (Jan 31 -> ... -> Jan 31, 2024)
        for (i = 0; i < 365; i = i + 1) begin
            send_ppd();
            // Check BCD validity of month after each PPD
            $sformat(context_str, "Test 4 day %0d", i+1);
            verify_month_bcd(expected_mon, context_str);
        end

        // After 365 days from Jan 31, 2023, we should be at Jan 31, 2024
        // (2023 is not a leap year, so 365 days)
        context_str = "Test 4 after full year";
        check_date(context_str);
        if (expected_mon !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 4: After full year, expected month 0x01, got 0x%02h", expected_mon);
        end
        if (expected_year !== 16'h2024) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 4: After full year, expected year 0x2024, got 0x%04h", expected_year);
        end

        // --------------------------------------------------------
        // Test 5: Leap year February transition
        // Set date to Feb 28, 2024 (leap year)
        // After one PPD, should be Feb 29
        // After another PPD, should be Mar 1
        // --------------------------------------------------------
        test_num = 5;
        $display("Test %0d: Leap year February transition", test_num);
        wb_write(16'h2024, 8'h02, 8'h28);  // Feb 28, 2024 (leap year)
        context_str = "Test 5 initial";
        check_date(context_str);
        send_ppd();  // Should become Feb 29
        context_str = "Test 5 after first PPD (Feb 29)";
        check_date(context_str);
        if (expected_day !== 8'h29 || expected_mon !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 5: Expected Feb 29, got month=0x%02h day=0x%02h",
                   expected_mon, expected_day);
        end
        send_ppd();  // Should become Mar 1
        context_str = "Test 5 after second PPD (Mar 1)";
        check_date(context_str);
        context_str = "Test 5";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 5: Expected month 0x03, got 0x%02h", expected_mon);
        end

        // --------------------------------------------------------
        // Test 6: Non-leap year February transition
        // Set date to Feb 28, 2023 (non-leap year)
        // After one PPD, should be Mar 1
        // --------------------------------------------------------
        test_num = 6;
        $display("Test %0d: Non-leap year February transition", test_num);
        wb_write(16'h2023, 8'h02, 8'h28);  // Feb 28, 2023
        context_str = "Test 6 initial";
        check_date(context_str);
        send_ppd();  // Should become Mar 1
        context_str = "Test 6 after PPD";
        check_date(context_str);
        context_str = "Test 6";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 6: Expected month 0x03, got 0x%02h", expected_mon);
        end

        // --------------------------------------------------------
        // Test 7: Month increment from 0x09 to 0x10 (Sep 30 -> Oct 1)
        // Explicitly verify BCD tens digit increments
        // --------------------------------------------------------
        test_num = 7;
        $display("Test %0d: BCD tens digit increment verification", test_num);
        wb_write(16'h2023, 8'h09, 8'h30);  // Sep 30
        context_str = "Test 7 initial";
        check_date(context_str);
        send_ppd();
        context_str = "Test 7 after PPD";
        check_date(context_str);
        if (expected_mon[7:4] !== 4'd1 || expected_mon[3:0] !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 7: BCD tens increment failed. Got 0x%02h", expected_mon);
        end

        // --------------------------------------------------------
        // Test 8: Year end with BCD month reset
        // Dec 31 -> Jan 1, verify month is 0x01 (not 0x00 or 0x13)
        // --------------------------------------------------------
        test_num = 8;
        $display("Test %0d: Year end BCD month reset", test_num);
        wb_write(16'h2099, 8'h12, 8'h31);  // Dec 31, 2099
        context_str = "Test 8 initial";
        check_date(context_str);
        send_ppd();  // Should become Jan 1, 2100
        context_str = "Test 8 after PPD";
        check_date(context_str);
        context_str = "Test 8";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 8: Month not reset to 0x01, got 0x%02h", expected_mon);
        end
        if (expected_year !== 16'h2100) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 8: Year not incremented, got 0x%04h", expected_year);
        end

        // --------------------------------------------------------
        // Test 9: Century transition (not leap year)
        // Feb 28, 2100 -> Mar 1, 2100 (2100 is not a leap year)
        // --------------------------------------------------------
        test_num = 9;
        $display("Test %0d: Century non-leap year transition", test_num);
        wb_write(16'h2100, 8'h02, 8'h28);  // Feb 28, 2100
        context_str = "Test 9 initial";
        check_date(context_str);
        send_ppd();  // Should become Mar 1
        context_str = "Test 9 after PPD";
        check_date(context_str);
        context_str = "Test 9";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 9: Expected Mar 1, got month 0x%02h", expected_mon);
        end

        // --------------------------------------------------------
        // Test 10: 400-year leap year transition
        // Feb 28, 2000 -> Feb 29, 2000 -> Mar 1, 2000
        // --------------------------------------------------------
        test_num = 10;
        $display("Test %0d: 400-year leap year transition", test_num);
        wb_write(16'h2000, 8'h02, 8'h28);  // Feb 28, 2000 (leap year)
        context_str = "Test 10 initial";
        check_date(context_str);
        send_ppd();  // Feb 29
        context_str = "Test 10 after first PPD";
        check_date(context_str);
        if (expected_day !== 8'h29 || expected_mon !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 10: Expected Feb 29, 2000");
        end
        send_ppd();  // Mar 1
        context_str = "Test 10 after second PPD";
        check_date(context_str);
        context_str = "Test 10";
        verify_month_bcd(expected_mon, context_str);
        if (expected_mon !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Test 10: Expected Mar 1, 2000");
        end

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

endmodule
