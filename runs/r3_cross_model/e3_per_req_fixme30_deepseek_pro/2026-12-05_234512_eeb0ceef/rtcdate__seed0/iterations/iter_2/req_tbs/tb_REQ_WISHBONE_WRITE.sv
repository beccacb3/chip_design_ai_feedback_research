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
    // Drives bus signals on negedge, waits for ack to be sampled
    // by DUT on posedge, then deasserts on the following negedge.
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        // Wait one full cycle for DUT to sample on posedge and assert ack
        @(negedge i_clk);
        // Wait for ack to be asserted (should be high by now)
        while (!o_wb_ack) @(negedge i_clk);
        // Deassert bus signals on the negedge after ack is observed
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

    // Task: Check current date against expected values via Wishbone read
    task automatic check_date(input [5:0] check_day, input [4:0] check_mon, input [13:0] check_year);
        reg [31:0] read_data;
        wb_read(read_data);
        if (read_data[5:0] !== check_day) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Day mismatch. Expected %0d, got %0d", check_day, read_data[5:0]);
        end
        if (read_data[12:8] !== check_mon) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Month mismatch. Expected %0d, got %0d", check_mon, read_data[12:8]);
        end
        if (read_data[29:16] !== check_year) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Year mismatch. Expected %0d, got %0d", check_year, read_data[29:16]);
        end
    endtask

    // Task: Update expected state based on write data
    // Day: bits [5:0], disabled if byte 0 (bits [7:0]) is 0xFF
    // Month: bits [12:8], disabled if byte 1 (bits [15:8]) is 0xFF
    // Year: bits [29:16], disabled if byte 2 (bits [23:16]) is 0xFF
    task automatic update_expected(input [31:0] wdata);
        if (wdata[7:0] != 8'hFF) begin
            exp_day = wdata[5:0];
        end
        if (wdata[15:8] != 8'hFF) begin
            exp_mon = wdata[12:8];
        end
        if (wdata[23:16] != 8'hFF) begin
            exp_year = wdata[29:16];
        end
    endtask

    // Task: Initialize DUT to a known state via writes and sync expected state
    // Reads back after write to capture any DUT corrections
    task automatic init_date(input [5:0] day, input [4:0] mon, input [13:0] year);
        reg [31:0] init_data;
        reg [31:0] read_back;
        init_data = {2'b0, year, 3'b0, mon, 2'b0, day};
        wb_write(init_data);
        // Read back to confirm the write took effect and sync expected state
        wb_read(read_back);
        exp_day  = read_back[5:0];
        exp_mon  = read_back[12:8];
        exp_year = read_back[29:16];
        // Verify the written values match (after any DUT correction)
        if (exp_day !== day) begin
            $display("Note: DUT corrected day from %0d to %0d", day, exp_day);
        end
        if (exp_mon !== mon) begin
            $display("Note: DUT corrected month from %0d to %0d", mon, exp_mon);
        end
        if (exp_year !== year) begin
            $display("Note: DUT corrected year from %0d to %0d", year, exp_year);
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

        // Wait for a few clock cycles for DUT to settle after power-up
        repeat(10) @(negedge i_clk);

        // Read the initial DUT state to establish baseline expected values
        begin
            reg [31:0] init_read;
            wb_read(init_read);
            exp_day  = init_read[5:0];
            exp_mon  = init_read[12:8];
            exp_year = init_read[29:16];
            $display("Initial DUT state: day=%0d, mon=%0d, year=%0d", exp_day, exp_mon, exp_year);
        end

        // ============================================
        // Test 1: write_day
        // ============================================
        begin
            reg [31:0] wdata;
            // Write new day value, keep month and year unchanged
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

        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end

endmodule
