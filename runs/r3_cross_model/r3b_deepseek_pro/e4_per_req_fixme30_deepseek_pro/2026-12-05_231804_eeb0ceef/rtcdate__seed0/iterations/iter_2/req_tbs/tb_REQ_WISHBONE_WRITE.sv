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

    // Helper function: build write data word from year, month, day
    // Specification: day[5:0], month[12:8], year[29:16]
    function [31:0] build_wdata(input [13:0] year,
                                input [4:0]  mon,
                                input [5:0]  day);
        reg [31:0] result;
        begin
            result = 32'h00000000;
            result[5:0]   = day;
            result[12:8]  = mon;
            result[29:16] = year;
            build_wdata = result;
        end
    endfunction

    // Task: Apply reset-like state by writing known initial values
    // We write 1/1/2024 as a known starting point
    task init_dut_state();
        reg [31:0] init_val;
        begin
            init_val = build_wdata(14'd2024, 5'd1, 6'd1);
            wb_write(init_val, 1'b0, 1'b0, 1'b0);
            exp_day  = 6'd1;
            exp_mon  = 5'd1;
            exp_year = 14'd2024;
        end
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
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Day mismatch. Expected %0d, got %0d",
                       test_id, check_day, rd[5:0]);
            end

            if (rd[12:8] !== check_mon) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Month mismatch. Expected %0d, got %0d",
                       test_id, check_mon, rd[12:8]);
            end

            if (rd[29:16] !== check_year) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: Year mismatch. Expected %0d, got %0d",
                       test_id, check_year, rd[29:16]);
            end
        end
    endtask

    // Task: Verify o_wb_stall is always 0
    task check_stall();
        begin
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] o_wb_stall is not 0");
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
        $display("Test %0d (init_state) PASSED", test_num);

        // =============================================
        // Test 1: write_day
        // =============================================
        test_num = 1;
        // Write day=15, disable mon and year
        wb_write(build_wdata(14'd2024, 5'd1, 6'd15), 1'b0, 1'b1, 1'b1);
        check_state(6'd15, exp_mon, exp_year, test_num);
        $display("Test %0d (write_day) PASSED", test_num);

        // =============================================
        // Test 2: write_month
        // =============================================
        test_num = 2;
        // Write mon=6, disable day and year
        wb_write(build_wdata(14'd2024, 5'd6, 6'd15), 1'b1, 1'b0, 1'b1);
        check_state(exp_day, 5'd6, exp_year, test_num);
        $display("Test %0d (write_month) PASSED", test_num);

        // =============================================
        // Test 3: write_year
        // =============================================
        test_num = 3;
        // Write year=2000, disable day and mon
        wb_write(build_wdata(14'd2000, 5'd6, 6'd15), 1'b1, 1'b1, 1'b0);
        check_state(exp_day, exp_mon, 14'd2000, test_num);
        $display("Test %0d (write_year) PASSED", test_num);

        // =============================================
        // Test 4: write_day_disabled
        // =============================================
        test_num = 4;
        // Current: day=15, mon=6, year=2000
        // Write mon=12, year=2016, day disabled
        wb_write(build_wdata(14'd2016, 5'd12, 6'd31), 1'b1, 1'b0, 1'b0);
        check_state(exp_day, 5'd12, 14'd2016, test_num);
        $display("Test %0d (write_day_disabled) PASSED", test_num);

        // =============================================
        // Test 5: write_month_disabled
        // =============================================
        test_num = 5;
        // Current: day=15, mon=12, year=2016
        // Write day=1, year=2020, mon disabled
        wb_write(build_wdata(14'd2020, 5'd12, 6'd1), 1'b0, 1'b1, 1'b0);
        check_state(6'd1, exp_mon, 14'd2020, test_num);
        $display("Test %0d (write_month_disabled) PASSED", test_num);

        // =============================================
        // Test 6: write_year_disabled
        // =============================================
        test_num = 6;
        // Current: day=1, mon=12, year=2020
        // Write day=28, mon=2, year disabled
        wb_write(build_wdata(14'd2020, 5'd2, 6'd28), 1'b0, 1'b0, 1'b1);
        check_state(6'd28, 5'd2, exp_year, test_num);
        $display("Test %0d (write_year_disabled) PASSED", test_num);

        // =============================================
        // Test 7: write_all_disabled
        // =============================================
        test_num = 7;
        // Current: day=28, mon=2, year=2020
        // All bytes 0xFF
        wb_write(build_wdata(14'd2020, 5'd2, 6'd28), 1'b1, 1'b1, 1'b1);
        check_state(exp_day, exp_mon, exp_year, test_num);
        $display("Test %0d (write_all_disabled) PASSED", test_num);

        // =============================================
        // Test 8: write_all_fields simultaneously
        // =============================================
        test_num = 8;
        wb_write(build_wdata(14'd2024, 5'd10, 6'd5), 1'b0, 1'b0, 1'b0);
        check_state(6'd5, 5'd10, 14'd2024, test_num);
        $display("Test %0d (write_all_fields) PASSED", test_num);

        // =============================================
        // Test 9: Boundary values - day=31, mon=12, year=4095
        // =============================================
        test_num = 9;
        wb_write(build_wdata(14'd4095, 5'd12, 6'd31), 1'b0, 1'b0, 1'b0);
        check_state(6'd31, 5'd12, 14'd4095, test_num);
        $display("Test %0d (boundary_max_values) PASSED", test_num);

        // =============================================
        // Test 10: Boundary values - day=1, mon=1, year=0
        // =============================================
        test_num = 10;
        wb_write(build_wdata(14'd0, 5'd1, 6'd1), 1'b0, 1'b0, 1'b0);
        check_state(6'd1, 5'd1, 14'd0, test_num);
        $display("Test %0d (boundary_min_values) PASSED", test_num);

        // =============================================
        // Test 11: Verify o_wb_ack timing and handshake
        // =============================================
        test_num = 11;
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        i_wb_data = build_wdata(14'd2020, 5'd3, 6'd10);

        @(negedge i_clk);
        // Check that ack is asserted within reasonable time
        if (o_wb_ack !== 1'b1) begin
            // Wait one more cycle
            @(negedge i_clk);
            if (o_wb_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Test %0d: o_wb_ack not asserted within 2 cycles", test_num);
            end
        end

        // Deassert
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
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
        wb_write(build_wdata(14'd2020, 5'd7, 6'd10), 1'b1, 1'b0, 1'b1);
        check_state(exp_day, 5'd7, exp_year, test_num);
        $display("Test %0d (partial_disable_day_year) PASSED", test_num);

        // =============================================
        // Test 14: Disable month and year, only update day
        // =============================================
        test_num = 14;
        wb_write(build_wdata(14'd2020, 5'd7, 6'd20), 1'b0, 1'b1, 1'b1);
        check_state(6'd20, exp_mon, exp_year, test_num);
        $display("Test %0d (partial_disable_mon_year) PASSED", test_num);

        // =============================================
        // Test 15: Disable day and month, only update year
        // =============================================
        test_num = 15;
        wb_write(build_wdata(14'd2004, 5'd7, 6'd20), 1'b1, 1'b1, 1'b0);
        check_state(exp_day, exp_mon, 14'd2004, test_num);
        $display("Test %0d (partial_disable_day_mon) PASSED", test_num);

        // =============================================
        // Test 16: Verify that 0xFF in non-disabled context writes 0x3F/0x1F/0x3FFF
        // =============================================
        test_num = 16;
        // Write day=0x3F (max 6-bit), mon=0x1F (max 5-bit), year=0x3FFF (max 14-bit)
        wb_write(build_wdata(14'h3FFF, 5'h1F, 6'h3F), 1'b0, 1'b0, 1'b0);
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
        i_wb_data = build_wdata(14'd1, 5'd1, 6'd1); // bogus data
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
        i_wb_data = build_wdata(14'd1, 5'd1, 6'd1); // bogus data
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
        i_wb_data = build_wdata(14'd1, 5'd1, 6'd1); // bogus data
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
        wb_write(build_wdata(14'd2016, 5'd5, 6'd10), 1'b0, 1'b0, 1'b0);
        check_state(6'd10, 5'd5, 14'd2016, test_num);

        wb_write(build_wdata(14'd2017, 5'd6, 6'd11), 1'b0, 1'b0, 1'b0);
        check_state(6'd11, 5'd6, 14'd2017, test_num);

        wb_write(build_wdata(14'd2018, 5'd7, 6'd12), 1'b0, 1'b0, 1'b0);
        check_state(6'd12, 5'd7, 14'd2018, test_num);
        $display("Test %0d (consecutive_writes) PASSED", test_num);

        // =============================================
        // Test 21: Leap year Feb 29 write
        // =============================================
        test_num = 21;
        wb_write(build_wdata(14'd2024, 5'd2, 6'd29), 1'b0, 1'b0, 1'b0);
        check_state(6'd29, 5'd2, 14'd2024, test_num);
        $display("Test %0d (leap_year_feb29) PASSED", test_num);

        // =============================================
        // Test 22: Non-leap year Feb 28 write
        // =============================================
        test_num = 22;
        wb_write(build_wdata(14'd2019, 5'd2, 6'd28), 1'b0, 1'b0, 1'b0);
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
        $finish;
    end

endmodule
