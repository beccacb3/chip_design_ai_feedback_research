`timescale 1ns / 1ps

module tb_REQ_WISHBONE_WRITE;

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

    // Helper variables
    integer test_num;
    reg [31:0] readback_data;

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

    // Task: Initialize all signals
    task automatic init_signals();
        i_clk     = 0;
        i_ppd     = 0;
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        i_wb_data = 32'h00000000;
        test_num  = 0;
    endtask

    // Task: Perform a Wishbone write operation
    // day_val, mon_val, year_val are the values to write.
    // If a byte is 0xFF, that field is disabled (not updated).
    task automatic wb_write(
        input [5:0]  day_val,
        input [4:0]  mon_val,
        input [13:0] year_val
    );
        reg [31:0] wdata;
        begin
            // Construct write data according to spec:
            // day   -> bits [5:0]
            // month -> bits [12:8]
            // year  -> bits [29:16]
            wdata = 32'h00000000;
            wdata[5:0]   = day_val;
            wdata[12:8]  = mon_val;
            wdata[29:16] = year_val;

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

            // Deassert bus signals
            i_wb_cyc  = 0;
            i_wb_stb  = 0;
            i_wb_we   = 0;
            i_wb_data = 32'h00000000;

            @(negedge i_clk);
        end
    endtask

    // Task: Perform a Wishbone read operation and return data
    task automatic wb_read(
        output [31:0] rdata
    );
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1;
            i_wb_stb  = 1;
            i_wb_we   = 0;

            // Wait for ack
            @(negedge i_clk);
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end

            rdata = o_wb_data;

            // Deassert bus signals
            i_wb_cyc  = 0;
            i_wb_stb  = 0;

            @(negedge i_clk);
        end
    endtask

    // Task: Check that DUT output matches expected values
    task automatic check_date(
        input [5:0]  check_day,
        input [4:0]  check_mon,
        input [13:0] check_year,
        input string  fail_msg
    );
        reg [31:0] rd;
        begin
            wb_read(rd);
            if (rd[5:0] !== check_day) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Day mismatch: expected %0d, got %0d",
                       fail_msg, check_day, rd[5:0]);
            end
            if (rd[12:8] !== check_mon) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Month mismatch: expected %0d, got %0d",
                       fail_msg, check_mon, rd[12:8]);
            end
            if (rd[29:16] !== check_year) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] %s - Year mismatch: expected %0d, got %0d",
                       fail_msg, check_year, rd[29:16]);
            end
        end
    endtask

    // Task: Update expected state after a write, considering disabled bytes
    task automatic update_expected(
        input [5:0]  w_day,
        input [4:0]  w_mon,
        input [13:0] w_year
    );
        begin
            // Day disabled if byte is 0xFF (i.e., w_day == 6'h3F)
            if (w_day != 6'h3F)
                exp_day = w_day;
            // Month disabled if byte is 0xFF (i.e., w_mon == 5'h1F)
            if (w_mon != 5'h1F)
                exp_mon = w_mon;
            // Year disabled if byte is 0xFF (i.e., w_year == 14'h3FFF)
            if (w_year != 14'h3FFF)
                exp_year = w_year;
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        init_signals();

        // Wait a few clocks for stability
        repeat(10) @(posedge i_clk);

        // Verify that o_wb_stall is always 0
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] o_wb_stall is not 0");
        end

        // --------------------------------------------------------
        // Initialize DUT to a known valid state
        // The DUT has date validation logic that corrects invalid
        // entries. We must start from a valid baseline so that
        // subsequent disabled-field writes don't trigger unwanted
        // corrections on fields we intended to leave unchanged.
        // --------------------------------------------------------
        wb_write(6'd1, 5'd1, 14'd2025);
        exp_day  = 6'd1;
        exp_mon  = 5'd1;
        exp_year = 14'd2025;
        check_date(exp_day, exp_mon, exp_year, "initialization");

        // --------------------------------------------------------
        // Test 1: write_day
        // Write day=15, month and year disabled (0xFF bytes)
        // --------------------------------------------------------
        test_num = 1;
        begin
            wb_write(6'd15, 5'h1F, 14'h3FFF);
            update_expected(6'd15, 5'h1F, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_day test");
            $display("Test %0d (write_day) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 2: write_month
        // Write month=6, day and year disabled
        // --------------------------------------------------------
        test_num = 2;
        begin
            wb_write(6'h3F, 5'd6, 14'h3FFF);
            update_expected(6'h3F, 5'd6, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_month test");
            $display("Test %0d (write_month) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 3: write_year
        // Write year=2030, day and month disabled
        // --------------------------------------------------------
        test_num = 3;
        begin
            wb_write(6'h3F, 5'h1F, 14'd2030);
            update_expected(6'h3F, 5'h1F, 14'd2030);
            check_date(exp_day, exp_mon, exp_year, "write_year test");
            $display("Test %0d (write_year) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 4: write_day_disabled
        // Day byte is 0xFF, so day should NOT change.
        // Write month=3, year=2026, day disabled.
        // --------------------------------------------------------
        test_num = 4;
        begin
            wb_write(6'h3F, 5'd3, 14'd2026);
            update_expected(6'h3F, 5'd3, 14'd2026);
            check_date(exp_day, exp_mon, exp_year, "write_day_disabled test");
            $display("Test %0d (write_day_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 5: write_month_disabled
        // Month byte is 0xFF, so month should NOT change.
        // Write day=28, year=2027, month disabled.
        // --------------------------------------------------------
        test_num = 5;
        begin
            wb_write(6'd28, 5'h1F, 14'd2027);
            update_expected(6'd28, 5'h1F, 14'd2027);
            check_date(exp_day, exp_mon, exp_year, "write_month_disabled test");
            $display("Test %0d (write_month_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 6: write_year_disabled
        // Year byte is 0xFF, so year should NOT change.
        // Write day=10, month=8, year disabled.
        // --------------------------------------------------------
        test_num = 6;
        begin
            wb_write(6'd10, 5'd8, 14'h3FFF);
            update_expected(6'd10, 5'd8, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_year_disabled test");
            $display("Test %0d (write_year_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 7: write_all_disabled
        // All bytes are 0xFF, nothing should change.
        // --------------------------------------------------------
        test_num = 7;
        begin
            wb_write(6'h3F, 5'h1F, 14'h3FFF);
            update_expected(6'h3F, 5'h1F, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_all_disabled test");
            $display("Test %0d (write_all_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 8: write_all_fields simultaneously
        // Write day=31, month=12, year=2035
        // --------------------------------------------------------
        test_num = 8;
        begin
            wb_write(6'd31, 5'd12, 14'd2035);
            update_expected(6'd31, 5'd12, 14'd2035);
            check_date(exp_day, exp_mon, exp_year, "write_all_fields test");
            $display("Test %0d (write_all_fields) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 9: boundary maximum values
        // Max day (31), max month (12), max year (0x3FFF = 16383)
        // --------------------------------------------------------
        test_num = 9;
        begin
            wb_write(6'd31, 5'd12, 14'h3FFF);
            update_expected(6'd31, 5'd12, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "boundary_max test");
            $display("Test %0d (boundary_max) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 10: boundary minimum values
        // Min day (1), min month (1), min year (0)
        // --------------------------------------------------------
        test_num = 10;
        begin
            wb_write(6'd1, 5'd1, 14'd0);
            update_expected(6'd1, 5'd1, 14'd0);
            check_date(exp_day, exp_mon, exp_year, "boundary_min test");
            $display("Test %0d (boundary_min) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 11: write_day with month=2 (February) to verify
        // no spurious correction when day is valid for the month
        // --------------------------------------------------------
        test_num = 11;
        begin
            // First set a valid February date
            wb_write(6'd1, 5'd2, 14'd2024);
            exp_day  = 6'd1;
            exp_mon  = 5'd2;
            exp_year = 14'd2024;
            check_date(exp_day, exp_mon, exp_year, "feb_prep");

            // Now write day=29 (valid for leap year 2024), month/year disabled
            wb_write(6'd29, 5'h1F, 14'h3FFF);
            update_expected(6'd29, 5'h1F, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_day_feb_leap test");
            $display("Test %0d (write_day_feb_leap) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 12: write_day with month=2, non-leap year, day=29
        // DUT validation should correct day to 28 (last day of Feb)
        // --------------------------------------------------------
        test_num = 12;
        begin
            // Set a non-leap year February date
            wb_write(6'd1, 5'd2, 14'd2023);
            exp_day  = 6'd1;
            exp_mon  = 5'd2;
            exp_year = 14'd2023;
            check_date(exp_day, exp_mon, exp_year, "feb_nonleap_prep");

            // Write day=29, month/year disabled. DUT should correct to 28.
            wb_write(6'd29, 5'h1F, 14'h3FFF);
            // The DUT validation corrects invalid day; we expect day=28
            exp_day = 6'd28;
            // month and year unchanged
            check_date(exp_day, exp_mon, exp_year, "write_day_feb_nonleap_correction test");
            $display("Test %0d (write_day_feb_nonleap_correction) PASSED", test_num);
        end

        // All tests passed
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end

endmodule
