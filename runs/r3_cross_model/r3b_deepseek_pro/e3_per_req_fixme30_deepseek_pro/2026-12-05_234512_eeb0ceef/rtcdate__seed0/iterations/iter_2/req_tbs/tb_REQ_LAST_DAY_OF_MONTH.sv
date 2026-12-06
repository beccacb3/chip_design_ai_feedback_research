module tb_REQ_LAST_DAY_OF_MONTH;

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

    // Wishbone write helper task
    // Drive on negedge to provide setup time before posedge where DUT samples.
    // Hold signals stable through the posedge, then deassert on next negedge.
    task automatic wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            // Wait for posedge where DUT samples and asserts ack
            @(posedge i_clk);
            // Wait for ack to be asserted (should be same cycle since o_wb_stall=0)
            if (!o_wb_ack) begin
                // If ack not yet asserted, wait one more posedge
                @(posedge i_clk);
            end
            // Deassert on negedge after ack
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            i_wb_data = 32'h0;
        end
    endtask

    // Wishbone read helper task
    task automatic wb_read;
        output [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b0;
            @(posedge i_clk);
            if (!o_wb_ack) begin
                @(posedge i_clk);
            end
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
        end
    endtask

    // Set date via Wishbone: data[31:16]=year, [15:8]=month, [7:0]=day
    // Verifies write success by reading back and checking
    task automatic set_date;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        reg [31:0]   wdata;
        reg [15:0]   rd_year;
        reg [7:0]    rd_month;
        reg [7:0]    rd_day;
        begin
            wdata = {year, month, day};
            wb_write(wdata);
            // Verify write was successful
            read_date(rd_year, rd_month, rd_day);
            if (rd_year !== year || rd_month !== month || rd_day !== day) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Write verification failed: wrote %04d-%02d-%02d, read back %04d-%02d-%02d",
                       year, month, day, rd_year, rd_month, rd_day);
            end
        end
    endtask

    // Pulse i_ppd for one clock cycle
    // Drive on negedge, hold through posedge where DUT samples
    task automatic pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
        end
    endtask

    // Read current date from DUT
    task automatic read_date;
        output [15:0] year;
        output [7:0]  month;
        output [7:0]  day;
        reg [31:0]    rdata;
        begin
            wb_read(rdata);
            year  = rdata[31:16];
            month = rdata[15:8];
            day   = rdata[7:0];
        end
    endtask

    // Check that advancing one day from a given date yields the expected next date
    task automatic check_next_day;
        input [15:0] cur_year;
        input [7:0]  cur_month;
        input [7:0]  cur_day;
        input [15:0] exp_year;
        input [7:0]  exp_month;
        input [7:0]  exp_day;
        reg [15:0]    rd_year;
        reg [7:0]     rd_month;
        reg [7:0]     rd_day;
        begin
            set_date(cur_year, cur_month, cur_day);
            pulse_ppd();
            // Wait one extra cycle for DUT to update outputs
            @(negedge i_clk);
            read_date(rd_year, rd_month, rd_day);
            if (rd_year !== exp_year || rd_month !== exp_month || rd_day !== exp_day) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] From %04d-%02d-%02d expected %04d-%02d-%02d, got %04d-%02d-%02d",
                       cur_year, cur_month, cur_day, exp_year, exp_month, exp_day, rd_year, rd_month, rd_day);
            end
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

        // Wait for a few clocks to ensure DUT is ready
        repeat(10) @(negedge i_clk);

        // ------------------------------------------------------------
        // Scenario: january_last_day
        // January has 31 days. Day 31 should roll to Feb 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd1, 8'd31, 16'd2023, 8'd2, 8'd1);

        // ------------------------------------------------------------
        // Scenario: february_leap_last_day
        // Leap year (2024 divisible by 4, not century). Feb 29 -> Mar 1.
        // ------------------------------------------------------------
        check_next_day(16'd2024, 8'd2, 8'd29, 16'd2024, 8'd3, 8'd1);

        // ------------------------------------------------------------
        // Scenario: february_nonleap_last_day
        // Non-leap year (2023). Feb 28 -> Mar 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd2, 8'd28, 16'd2023, 8'd3, 8'd1);

        // ------------------------------------------------------------
        // Scenario: april_last_day
        // April has 30 days. Day 30 -> May 1.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd4, 8'd30, 16'd2023, 8'd5, 8'd1);

        // ------------------------------------------------------------
        // Scenario: december_last_day
        // December 31 -> January 1 of next year.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd12, 8'd31, 16'd2024, 8'd1, 8'd1);

        // ------------------------------------------------------------
        // Scenario: invalid_month
        // Month 13 is invalid. Specification says last_day_of_month flag = 0.
        // The DUT should not treat it as last day; day should increment normally.
        // We set month=13, day=15, expect day=16, month=13, year unchanged.
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd13, 8'd15, 16'd2023, 8'd13, 8'd16);

        // ------------------------------------------------------------
        // Scenario: february_leap_not_last_day
        // Leap year, Feb 28 is not last day. Should go to Feb 29.
        // ------------------------------------------------------------
        check_next_day(16'd2024, 8'd2, 8'd28, 16'd2024, 8'd2, 8'd29);

        // ------------------------------------------------------------
        // Scenario: ordinary_non_last_day
        // Ordinary day in middle of month (March 15 -> March 16).
        // ------------------------------------------------------------
        check_next_day(16'd2023, 8'd3, 8'd15, 16'd2023, 8'd3, 8'd16);

        // All checks passed
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

endmodule
