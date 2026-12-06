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

    // Task: Perform a Wishbone write to set the date registers
    task automatic wb_write(input logic [31:0] data);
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
    endtask

    // Task: Generate a single pulse-per-day
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd = 1'b1;
        @(negedge i_clk);
        i_ppd = 1'b0;
    endtask

    // Task: Read back the date via Wishbone and check expected values
    task automatic check_date(
        input logic [15:0] exp_year,
        input logic [7:0]  exp_mon,
        input logic [7:0]  exp_day
    );
        logic [31:0] read_data;
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        read_data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        @(negedge i_clk);

        // o_wb_data format: {year[15:0], mon[7:0], day[7:0]} (spec inferred from typical RTC layout)
        if (read_data[7:0] !== exp_day)
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Day mismatch: expected %0d, got %0d", exp_day, read_data[7:0]);
        if (read_data[15:8] !== exp_mon)
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Month mismatch: expected %0d, got %0d", exp_mon, read_data[15:8]);
        if (read_data[31:16] !== exp_year)
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Year mismatch: expected %0d, got %0d", exp_year, read_data[31:16]);
    endtask

    // Task: Set date and verify it was written correctly
    task automatic set_and_verify(
        input logic [15:0] year,
        input logic [7:0]  mon,
        input logic [7:0]  day
    );
        logic [31:0] wdata;
        wdata = {year, mon, day};
        wb_write(wdata);
        check_date(year, mon, day);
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

        // Wait for a few clocks to ensure DUT is out of any initial state
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Scenario: december_last_day
        // Set date to December 31, 2023 (non-leap year).
        // After one PPD, the date should roll to January 1, 2024.
        // The last_day_of_year flag should be asserted internally,
        // which we verify by observing the correct date transition.
        // ------------------------------------------------------------
        $display("Test: december_last_day");
        set_and_verify(16'd2023, 8'd12, 8'd31);
        pulse_ppd();
        // After PPD, date should be Jan 1, 2024
        check_date(16'd2024, 8'd1, 8'd1);

        // ------------------------------------------------------------
        // Scenario: not_december
        // Set date to November 30, 2023.
        // After one PPD, date should become December 1, 2023.
        // The last_day_of_year flag should NOT be asserted.
        // ------------------------------------------------------------
        $display("Test: not_december");
        set_and_verify(16'd2023, 8'd11, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd12, 8'd1);

        // Additional corner: last day of February in leap year (Feb 29, 2024)
        // Should roll to March 1, 2024, not trigger last_day_of_year.
        $display("Test: feb_leap_last_day (not_december)");
        set_and_verify(16'd2024, 8'd2, 8'd29);
        pulse_ppd();
        check_date(16'd2024, 8'd3, 8'd1);

        // Additional corner: last day of February in non-leap year (Feb 28, 2023)
        // Should roll to March 1, 2023.
        $display("Test: feb_nonleap_last_day (not_december)");
        set_and_verify(16'd2023, 8'd2, 8'd28);
        pulse_ppd();
        check_date(16'd2023, 8'd3, 8'd1);

        // Additional corner: December 31 in a leap year (2024)
        // Should roll to Jan 1, 2025.
        $display("Test: december_last_day_leap_year");
        set_and_verify(16'd2024, 8'd12, 8'd31);
        pulse_ppd();
        check_date(16'd2025, 8'd1, 8'd1);

        // Additional corner: Not last day of December (Dec 30)
        // Should increment to Dec 31, not roll year.
        $display("Test: not_last_day_of_december");
        set_and_verify(16'd2023, 8'd12, 8'd30);
        pulse_ppd();
        check_date(16'd2023, 8'd12, 8'd31);

        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

endmodule
