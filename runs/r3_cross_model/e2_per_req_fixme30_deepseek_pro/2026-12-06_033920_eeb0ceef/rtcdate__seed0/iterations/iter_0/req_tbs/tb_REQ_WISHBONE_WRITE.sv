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
        exp_day   = 6'd1;
        exp_mon   = 5'd1;
        exp_year  = 14'd2024;
        test_num  = 0;
    endtask

    // Task: Apply reset-like state by writing known initial values
    // We write 1/1/2024 as the initial date for all tests.
    task automatic init_dut_state();
        // Write day=1, month=1, year=2024
        wb_write(6'd1, 5'd1, 14'd2024);
        exp_day  = 6'd1;
        exp_mon  = 5'd1;
        exp_year = 14'd2024;
    endtask

    // Task: Perform a Wishbone write operation
    // day_val, mon_val, year_val are the values to write.
    // If a byte is 8'hFF, that field is disabled (not updated).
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
        repeat(5) @(posedge i_clk);

        // Initialize DUT to known state: 1/1/2024
        init_dut_state();

        // Verify initial state
        check_date(exp_day, exp_mon, exp_year, "Initial state check");

        // --------------------------------------------------------
        // Test 1: write_day
        // --------------------------------------------------------
        test_num = 1;
        begin
            wb_write(6'd15, 5'h1F, 14'h3FFF); // day=15, month/year disabled
            update_expected(6'd15, 5'h1F, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_day test");
            $display("Test %0d (write_day) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 2: write_month
        // --------------------------------------------------------
        test_num = 2;
        begin
            wb_write(6'h3F, 5'd6, 14'h3FFF); // month=6, day/year disabled
            update_expected(6'h3F, 5'd6, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_month test");
            $display("Test %0d (write_month) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 3: write_year
        // --------------------------------------------------------
        test_num = 3;
        begin
            wb_write(6'h3F, 5'h1F, 14'd2025); // year=2025, day/month disabled
            update_expected(6'h3F, 5'h1F, 14'd2025);
            check_date(exp_day, exp_mon, exp_year, "write_year test");
            $display("Test %0d (write_year) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 4: write_day_disabled
        // --------------------------------------------------------
        test_num = 4;
        begin
            // Attempt to write day=10, but day byte is 0xFF -> disabled
            wb_write(6'h3F, 5'd3, 14'd2026); // day disabled, month=3, year=2026
            update_expected(6'h3F, 5'd3, 14'd2026);
            check_date(exp_day, exp_mon, exp_year, "write_day_disabled test");
            $display("Test %0d (write_day_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 5: write_month_disabled
        // --------------------------------------------------------
        test_num = 5;
        begin
            // Attempt to write month=12, but month byte is 0xFF -> disabled
            wb_write(6'd28, 5'h1F, 14'd2027); // month disabled, day=28, year=2027
            update_expected(6'd28, 5'h1F, 14'd2027);
            check_date(exp_day, exp_mon, exp_year, "write_month_disabled test");
            $display("Test %0d (write_month_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 6: write_year_disabled
        // --------------------------------------------------------
        test_num = 6;
        begin
            // Attempt to write year=2030, but year byte is 0xFF -> disabled
            wb_write(6'd1, 5'd1, 14'h3FFF); // year disabled, day=1, month=1
            update_expected(6'd1, 5'd1, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_year_disabled test");
            $display("Test %0d (write_year_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Test 7: write_all_disabled
        // --------------------------------------------------------
        test_num = 7;
        begin
            // All bytes disabled: day=0xFF, month=0xFF, year=0xFF
            wb_write(6'h3F, 5'h1F, 14'h3FFF);
            update_expected(6'h3F, 5'h1F, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "write_all_disabled test");
            $display("Test %0d (write_all_disabled) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Additional corner case: write all fields simultaneously
        // --------------------------------------------------------
        test_num = 8;
        begin
            wb_write(6'd31, 5'd12, 14'd2035); // day=31, month=12, year=2035
            update_expected(6'd31, 5'd12, 14'd2035);
            check_date(exp_day, exp_mon, exp_year, "write_all_fields test");
            $display("Test %0d (write_all_fields) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Additional corner case: boundary values
        // --------------------------------------------------------
        test_num = 9;
        begin
            // Max day (31), max month (12), max year (0x3FFF = 16383)
            wb_write(6'd31, 5'd12, 14'h3FFF);
            update_expected(6'd31, 5'd12, 14'h3FFF);
            check_date(exp_day, exp_mon, exp_year, "boundary_max test");
            $display("Test %0d (boundary_max) PASSED", test_num);
        end

        test_num = 10;
        begin
            // Min values: day=1, month=1, year=0
            wb_write(6'd1, 5'd1, 14'd0);
            update_expected(6'd1, 5'd1, 14'd0);
            check_date(exp_day, exp_mon, exp_year, "boundary_min test");
            $display("Test %0d (boundary_min) PASSED", test_num);
        end

        // --------------------------------------------------------
        // Verify that o_wb_stall is always 0
        // --------------------------------------------------------
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] o_wb_stall is not 0");
        end

        // All tests passed
        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end

endmodule
