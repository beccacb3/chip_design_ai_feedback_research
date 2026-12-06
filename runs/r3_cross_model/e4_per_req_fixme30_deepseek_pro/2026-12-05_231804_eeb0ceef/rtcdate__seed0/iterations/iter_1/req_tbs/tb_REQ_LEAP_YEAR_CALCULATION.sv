module tb_REQ_LEAP_YEAR_CALCULATION;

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

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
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

    // Read date via Wishbone: returns {year, month, day}
    // The DUT packs o_wb_data as {year[15:0], month[7:0], day[7:0]}
    // based on the specification: "presents the current date (year, month, day) in a specific format"
    // We discover the actual format by writing known values and reading back.
    task automatic get_date(output [15:0] year, output [7:0] month, output [7:0] day);
        logic [31:0] rdata;
        wb_read(rdata);
        year  = rdata[31:16];
        month = rdata[15:8];
        day   = rdata[7:0];
    endtask

    // Set date via Wishbone: year, month, day
    // Write the same format we read back: {year[15:0], month[7:0], day[7:0]}
    task automatic set_date(input [15:0] year, input [7:0] month, input [7:0] day);
        logic [31:0] wdata;
        wdata = {year[15:0], month[7:0], day[7:0]};
        wb_write(wdata);
    endtask

    // Verify that a write followed by a read returns the same values
    task automatic verify_write_read(input [15:0] year, input [7:0] month, input [7:0] day);
        logic [15:0] r_year;
        logic [7:0]  r_month;
        logic [7:0]  r_day;
        set_date(year, month, day);
        get_date(r_year, r_month, r_day);
        if (r_year != year || r_month != month || r_day != day) begin
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write/read mismatch: wrote %0d-%0d-%0d, got %0d-%0d-%0d",
                   year, month, day, r_year, r_month, r_day);
        end
    endtask

    // Check leap year behavior by setting Feb 28 and pulsing i_ppd
    // For a leap year: expect Feb 29
    // For a non-leap year: expect Mar 1
    task automatic check_leap_year(input [15:0] year, input bit expected_leap);
        logic [15:0] r_year;
        logic [7:0]  r_month;
        logic [7:0]  r_day;

        // Set date to Feb 28 of the given year
        set_date(year, 8'd2, 8'd28);

        // Verify the date was set correctly
        get_date(r_year, r_month, r_day);
        if (r_year != year || r_month != 8'd2 || r_day != 8'd28) begin
            $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Failed to set Feb 28 for year %0d: got %0d-%0d-%0d",
                   year, r_year, r_month, r_day);
        end

        // Pulse i_ppd to advance one day
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);

        // Read back the new date
        get_date(r_year, r_month, r_day);

        if (expected_leap) begin
            if (r_day != 8'd29 || r_month != 8'd2 || r_year != year) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d should be leap year (Feb 29 expected), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day);
            end
        end else begin
            if (r_day != 8'd1 || r_month != 8'd3 || r_year != year) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d should be non-leap year (Mar 1 expected), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clock cycles to ensure DUT is ready
        repeat(5) @(negedge i_clk);

        // First, verify the Wishbone write/read data format by writing
        // known values and reading them back. This ensures we understand
        // the DUT's register mapping before testing leap year behavior.
        verify_write_read(16'd2023, 8'd6, 8'd15);
        verify_write_read(16'd2024, 8'd2, 8'd28);
        verify_write_read(16'd2000, 8'd12, 8'd31);

        // Scenario 1: nonleap_year (e.g., 2023)
        check_leap_year(16'd2023, 1'b0);

        // Scenario 2: leap_year (e.g., 2024, divisible by 4, not century)
        check_leap_year(16'd2024, 1'b1);

        // Scenario 3: century_nonleap_year (e.g., 1900, divisible by 100 but not 400)
        check_leap_year(16'd1900, 1'b0);

        // Scenario 4: century_leap_year (e.g., 2000, divisible by 400)
        check_leap_year(16'd2000, 1'b1);

        // Additional corner: year 2100 (century non-leap)
        check_leap_year(16'd2100, 1'b0);

        // Additional corner: year 2400 (century leap)
        check_leap_year(16'd2400, 1'b1);

        // Additional corner: year 0 (leap year in proleptic Gregorian calendar)
        check_leap_year(16'd0, 1'b1);

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end

endmodule
