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

    // Set date via Wishbone: year, month, day packed as {year[15:0], month[7:0], day[7:0]}
    task automatic set_date(input [15:0] year, input [7:0] month, input [7:0] day);
        logic [31:0] wdata;
        wdata = {year, month, day};
        wb_write(wdata);
    endtask

    // Read date via Wishbone
    task automatic get_date(output [15:0] year, output [7:0] month, output [7:0] day);
        logic [31:0] rdata;
        wb_read(rdata);
        year  = rdata[31:16];
        month = rdata[15:8];
        day   = rdata[7:0];
    endtask

    // Pulse a single day
    task automatic pulse_day();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
        @(negedge i_clk);
    endtask

    // Check leap year flag indirectly by advancing to Feb 29 and verifying rollover behavior
    // We set date to Feb 28 of the test year, pulse one day, and read back the date.
    // If leap year: date should become Feb 29.
    // If non-leap: date should become Mar 1.
    task automatic check_leap_year_behavior(input [15:0] year, input bit expect_leap);
        logic [15:0] r_year;
        logic [7:0]  r_month;
        logic [7:0]  r_day;

        // Set to Feb 28 of the test year
        set_date(year, 8'd2, 8'd28);

        // Pulse one day
        pulse_day();

        // Read back
        get_date(r_year, r_month, r_day);

        if (expect_leap) begin
            if (r_month != 8'd2 || r_day != 8'd29)
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d expected leap year (Feb 29), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day);
        end else begin
            if (r_month != 8'd3 || r_day != 8'd1)
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year %0d expected non-leap year (Mar 1), got %0d-%0d-%0d",
                       year, r_year, r_month, r_day);
        end
    endtask

    // Test sequence
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for reset-like stabilization (DUT has no explicit reset, but let clocks run)
        repeat(5) @(negedge i_clk);

        // ------------------------------------------------------------
        // Scenario 1: Non-leap year (e.g., 2023)
        // ------------------------------------------------------------
        check_leap_year_behavior(16'd2023, 1'b0);

        // ------------------------------------------------------------
        // Scenario 2: Leap year divisible by 4, not century (e.g., 2024)
        // ------------------------------------------------------------
        check_leap_year_behavior(16'd2024, 1'b1);

        // ------------------------------------------------------------
        // Scenario 3: Century non-leap year (e.g., 1900)
        // ------------------------------------------------------------
        check_leap_year_behavior(16'd1900, 1'b0);

        // ------------------------------------------------------------
        // Scenario 4: Century leap year divisible by 400 (e.g., 2000)
        // ------------------------------------------------------------
        check_leap_year_behavior(16'd2000, 1'b1);

        // Additional boundary: year 2100 (century, not divisible by 400)
        check_leap_year_behavior(16'd2100, 1'b0);

        // Additional boundary: year 2400 (divisible by 400)
        check_leap_year_behavior(16'd2400, 1'b1);

        // Additional: year 0 (divisible by 4, by 100, by 400? 0/400=0, so leap)
        check_leap_year_behavior(16'd0, 1'b1);

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end

endmodule
