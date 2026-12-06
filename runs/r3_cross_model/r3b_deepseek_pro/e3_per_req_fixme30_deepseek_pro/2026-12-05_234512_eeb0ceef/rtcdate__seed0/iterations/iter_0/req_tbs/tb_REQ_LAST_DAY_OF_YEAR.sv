module tb_REQ_LAST_DAY_OF_YEAR;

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
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Year mismatch: expected %0d, got %0d", exp_year, rdata[31:16]);
        end
        if (rdata[15:8] != exp_mon) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Month mismatch: expected %0d, got %0d", exp_mon, rdata[15:8]);
        end
        if (rdata[7:0] != exp_day) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Day mismatch: expected %0d, got %0d", exp_day, rdata[7:0]);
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
        $finish;
    end

endmodule
