module tb_REQ_WISHBONE_READ;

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
    // Drives control signals on negedge, waits two posedge cycles for ack to assert
    task automatic wb_read(
        output logic [31:0] data,
        output logic        ack
    );
        // Drive control signals away from DUT sampling edge
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait one full cycle for DUT to sample inputs
        @(posedge i_clk);
        // Wait second posedge for registered ack to assert
        @(posedge i_clk);

        // Sample ack and data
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

        // Wait two posedge cycles for registered ack
        @(posedge i_clk);
        @(posedge i_clk);

        // Deassert control signals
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

        // Wait for DUT to stabilize after power-up
        repeat(10) @(posedge i_clk);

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
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted");

            // Check data format
            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day));
        end

        // Test 2: Verify o_wb_stall is always deasserted
        begin
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not deasserted");
        end

        // Test 3: Read after date change (advance one day to Feb 29)
        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            if (ack !== 1'b1)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after date change");

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after date change. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day));
        end

        // Test 4: Read after month rollover (Feb 29 -> Mar 1)
        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        ack;
            wb_read(rd_data, ack);

            if (ack !== 1'b1)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after month rollover");

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after month rollover. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day));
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
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read ack not asserted after year rollover");

            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Read data mismatch after year rollover. Got %h, expected %h",
                       rd_data, expected_wb_data(exp_year, exp_mon, exp_day));
        end

        // Test 6: Verify no stall during back-to-back reads
        begin
            logic [31:0] rd_data1, rd_data2;
            logic        ack1, ack2;

            wb_read(rd_data1, ack1);
            wb_read(rd_data2, ack2);

            if (ack1 !== 1'b1 || ack2 !== 1'b1)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Back-to-back read ack not asserted");

            if (rd_data1 !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] First back-to-back read data mismatch");

            if (rd_data2 !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Second back-to-back read data mismatch");
        end

        // Test 7: Read with cyc but no stb should not ack
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;

            // Wait two cycles to allow any potential ack to appear
            @(posedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack asserted without stb");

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
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Ack asserted without cyc");

            @(negedge i_clk);
            i_wb_stb = 1'b0;
        end

        // Test 9: Read during write operation (we=1) - o_wb_data should still show current date
        begin
            logic [31:0] rd_data;
            logic        ack;

            // Do a normal read first to confirm current state
            wb_read(rd_data, ack);
            if (rd_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Pre-check read data mismatch");

            // Now perform a write and check that o_wb_data still reflects current date
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = expected_wb_data(16'd2030, 4'd6, 5'd15);

            // Wait for DUT to sample and respond
            @(posedge i_clk);
            @(posedge i_clk);

            // During write, o_wb_data should still show current date (not the write data)
            if (o_wb_data !== expected_wb_data(exp_year, exp_mon, exp_day))
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_data does not show current date during write. Got %h, expected %h",
                       o_wb_data, expected_wb_data(exp_year, exp_mon, exp_day));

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
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during idle");

            // Check during read cycle
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during read cycle");
            @(posedge i_clk);
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during read cycle (posedge)");
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;

            // Check during write cycle
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            @(negedge i_clk);
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during write cycle");
            @(posedge i_clk);
            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall not 0 during write cycle (posedge)");
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
        end

        // All tests passed
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

endmodule
