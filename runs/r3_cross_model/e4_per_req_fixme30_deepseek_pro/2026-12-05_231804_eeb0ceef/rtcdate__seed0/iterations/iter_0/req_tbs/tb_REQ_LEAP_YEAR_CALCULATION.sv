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

    // Set date via Wishbone: year, month, day
    task automatic set_date(input [15:0] year, input [7:0] month, input [7:0] day);
        logic [31:0] wdata;
        wdata = {year[15:0], month[7:0], day[7:0]};
        wb_write(wdata);
    endtask

    // Read date via Wishbone: returns {year, month, day}
    task automatic get_date(output [15:0] year, output [7:0] month, output [7:0] day);
        logic [31:0] rdata;
        wb_read(rdata);
        year  = rdata[31:16];
        month = rdata[15:8];
        day   = rdata[7:0];
    endtask

    // Check leap year flag indirectly by advancing to Feb 29 and reading back
    // We set a date in February, then pulse i_ppd to see if day becomes 29 or 1 (March)
    // For a leap year, after Feb 28, day should become 29.
    // For a non-leap year, after Feb 28, day should become 1 and month should become 3.
    task automatic check_leap_year(input [15:0] year, input bit expected_leap);
        logic [15:0] r_year;
        logic [7:0]  r_month, r_day;
        // Set date to Feb 28 of the given year
        set_date(year, 8'd2, 8'd28);
        // Pulse i_ppd to advance to next day
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
        // Read back date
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

        // Additional corner: year 0 (leap year? divisible by 4, not century -> leap)
        // Note: Year 0 is a leap year in proleptic Gregorian calendar.
        check_leap_year(16'd0, 1'b1);

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end

endmodule
