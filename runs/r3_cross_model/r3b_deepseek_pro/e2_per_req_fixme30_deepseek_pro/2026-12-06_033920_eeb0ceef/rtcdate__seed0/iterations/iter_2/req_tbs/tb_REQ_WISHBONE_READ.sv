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

    // Helper function to pack expected date into 32-bit format
    function automatic logic [31:0] pack_date(
        input [15:0] year,
        input [3:0]  mon,
        input [4:0]  day
    );
        // Format: {2'h0, r_year, 3'h0, r_mon, 2'h0, r_day}
        return {2'b00, year, 3'b000, mon, 2'b00, day};
    endfunction

    // Task to perform a Wishbone read cycle
    // Drives on negedge, waits one full posedge for DUT to register,
    // then samples on the following negedge to avoid races.
    task automatic wb_read(
        output logic [31:0] data,
        output logic        ack
    );
        // Drive read transaction on negedge
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h0;

        // Wait one posedge for DUT to assert o_wb_ack and update o_wb_data
        @(posedge i_clk);
        // Wait until after the posedge to sample (use negedge)
        @(negedge i_clk);
        ack  = o_wb_ack;
        data = o_wb_data;

        // End transaction
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
    endtask

    // Task to write date via Wishbone
    task automatic wb_write(
        input [15:0] year,
        input [3:0]  mon,
        input [4:0]  day
    );
        logic [31:0] wdata;
        wdata = pack_date(year, mon, day);

        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= wdata;

        // Wait for DUT to register the write
        @(posedge i_clk);
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
    endtask

    // Task to advance days using i_ppd
    task automatic advance_days(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(negedge i_clk);
            i_ppd <= 1'b1;
            @(negedge i_clk);
            i_ppd <= 1'b0;
        end
    endtask

    // Task to update expected date after advancing one day
    task automatic update_expected_date;
        logic        is_leap;
        logic [4:0]  last_day;
        logic [15:0] year_temp;
        logic [3:0]  mon_temp;
        logic [4:0]  day_temp;

        year_temp = exp_year;
        mon_temp  = exp_mon;
        day_temp  = exp_day;

        // Leap year calculation
        is_leap = ((year_temp % 4) == 0) && (((year_temp % 100) != 0) || ((year_temp % 400) == 0));

        // Determine last day of current month
        case (mon_temp)
            4'd1, 4'd3, 4'd5, 4'd7, 4'd8, 4'd10, 4'd12: last_day = 5'd31;
            4'd4, 4'd6, 4'd9, 4'd11:                        last_day = 5'd30;
            4'd2: begin
                if (is_leap)
                    last_day = 5'd29;
                else
                    last_day = 5'd28;
            end
            default: last_day = 5'd31; // Should not happen
        endcase

        if (day_temp == last_day) begin
            day_temp = 5'd1;
            if (mon_temp == 4'd12) begin
                mon_temp  = 4'd1;
                year_temp = year_temp + 16'd1;
            end else begin
                mon_temp = mon_temp + 4'd1;
            end
        end else begin
            day_temp = day_temp + 5'd1;
        end

        exp_year = year_temp;
        exp_mon  = mon_temp;
        exp_day  = day_temp;
    endtask

    // Initialization
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for clocks to run (DUT has no explicit reset)
        repeat(5) @(posedge i_clk);

        // ============================================
        // Test 1: Verify o_wb_stall is always deasserted
        // ============================================
        $display("Test 1: Checking o_wb_stall is always 0");
        // Check stall in idle state
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 in idle state");
        end

        // Check stall during a read transaction
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_stall is not 0 during read transaction");
        end
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;

        // ============================================
        // Test 2: Read operation - initial date check
        // ============================================
        $display("Test 2: Read initial date");
        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            // Check ack is asserted
            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during read");
            end

            // DUT initial values: r_year=16'h0, r_mon=4'h1, r_day=5'h1
            // Expected packed format: {2'h0, 16'h0, 3'h0, 4'h1, 2'h0, 5'h1}
            if (rd_data !== pack_date(16'h0, 4'h1, 5'h1)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Initial date read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(16'h0, 4'h1, 5'h1));
            end
        end

        // Initialize expected date tracking
        exp_year = 16'h0;
        exp_mon  = 4'h1;
        exp_day  = 5'h1;

        // ============================================
        // Test 3: Read after advancing several days
        // ============================================
        $display("Test 3: Read after advancing days");
        // Advance 10 days
        advance_days(10);
        begin
            int i;
            for (i = 0; i < 10; i++) begin
                update_expected_date();
            end
        end

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during read after day advance");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Date read mismatch after 10 days. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 4: Read after writing a specific date
        // ============================================
        $display("Test 4: Read after writing a specific date");
        // Write a known date: 2024-02-28 (leap year)
        wb_write(16'd2024, 4'd2, 5'd28);
        exp_year = 16'd2024;
        exp_mon  = 4'd2;
        exp_day  = 5'd28;

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during read after write");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Date read mismatch after write. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 5: Read after leap year transition (Feb 28 -> Feb 29)
        // ============================================
        $display("Test 5: Read after leap year Feb 28 -> Feb 29");
        advance_days(1);
        update_expected_date(); // Should be Feb 29

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during leap year read");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Leap year Feb 29 read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 6: Read after month transition
        // ============================================
        $display("Test 6: Read after month transition (Feb 29 -> Mar 1)");
        advance_days(1);
        update_expected_date(); // Should be Mar 1

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during month transition read");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Month transition read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 7: Read after year transition
        // ============================================
        $display("Test 7: Read after year transition");
        // Write Dec 31, 2023
        wb_write(16'd2023, 4'd12, 5'd31);
        exp_year = 16'd2023;
        exp_mon  = 4'd12;
        exp_day  = 5'd31;

        // Advance one day to Jan 1, 2024
        advance_days(1);
        update_expected_date();

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during year transition read");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Year transition read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 8: Multiple consecutive reads
        // ============================================
        $display("Test 8: Multiple consecutive reads");
        begin
            int i;
            for (i = 0; i < 5; i++) begin
                logic [31:0] rd_data;
                logic        rd_ack;
                wb_read(rd_data, rd_ack);

                if (rd_ack !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during consecutive read %0d", i);
                end

                if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                    $fatal(1, "FAIL: [REQ_WISHBONE_READ] Consecutive read %0d mismatch. Got 0x%08h, expected 0x%08h",
                           i, rd_data, pack_date(exp_year, exp_mon, exp_day));
                end
            end
        end

        // ============================================
        // Test 9: Read without strobe - ack should not assert
        // ============================================
        $display("Test 9: Read without strobe");
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);  // Wait for registered output
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack asserted without strobe");
        end
        i_wb_cyc <= 1'b0;

        // ============================================
        // Test 10: Read without cyc - ack should not assert
        // ============================================
        $display("Test 10: Read without cyc");
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);  // Wait for registered output
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack asserted without cyc");
        end
        i_wb_stb <= 1'b0;

        // ============================================
        // Test 11: Read with non-leap year century (1900)
        // ============================================
        $display("Test 11: Read with non-leap century year");
        wb_write(16'd1900, 4'd2, 5'd28);
        exp_year = 16'd1900;
        exp_mon  = 4'd2;
        exp_day  = 5'd28;

        advance_days(1);
        update_expected_date(); // Should be Mar 1 (1900 is not leap)

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during century year read");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Century year read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 12: Read with leap year divisible by 400 (2000)
        // ============================================
        $display("Test 12: Read with leap year divisible by 400");
        wb_write(16'd2000, 4'd2, 5'd28);
        exp_year = 16'd2000;
        exp_mon  = 4'd2;
        exp_day  = 5'd28;

        advance_days(1);
        update_expected_date(); // Should be Feb 29 (2000 is leap)

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during 400-divisible year read");
            end

            if (rd_data !== pack_date(exp_year, exp_mon, exp_day)) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] 400-divisible year read mismatch. Got 0x%08h, expected 0x%08h",
                       rd_data, pack_date(exp_year, exp_mon, exp_day));
            end
        end

        // ============================================
        // Test 13: Read data format verification
        // ============================================
        $display("Test 13: Read data format verification");
        wb_write(16'hABCD, 4'hE, 5'h1F);
        exp_year = 16'hABCD;
        exp_mon  = 4'hE;
        exp_day  = 5'h1F;

        begin
            logic [31:0] rd_data;
            logic        rd_ack;
            wb_read(rd_data, rd_ack);

            if (rd_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] o_wb_ack not asserted during format check");
            end

            // Verify exact bit positions
            // Bits [31:30] should be 0
            if (rd_data[31:30] !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Bits [31:30] not zero. Got %b", rd_data[31:30]);
            end
            // Bits [29:14] should be year
            if (rd_data[29:14] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Year field mismatch. Got 0x%04h, expected 0x%04h",
                       rd_data[29:14], exp_year);
            end
            // Bits [13:11] should be 0
            if (rd_data[13:11] !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Bits [13:11] not zero. Got %b", rd_data[13:11]);
            end
            // Bits [10:7] should be month
            if (rd_data[10:7] !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Month field mismatch. Got 0x%01h, expected 0x%01h",
                       rd_data[10:7], exp_mon);
            end
            // Bits [6:5] should be 0
            if (rd_data[6:5] !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Bits [6:5] not zero. Got %b", rd_data[6:5]);
            end
            // Bits [4:0] should be day
            if (rd_data[4:0] !== exp_day) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Day field mismatch. Got 0x%02h, expected 0x%02h",
                       rd_data[4:0], exp_day);
            end
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

endmodule
