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

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Wishbone write helper task
    // Drives signals on negedge, holds through the next posedge where DUT samples.
    task automatic wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            // Wait for ack on posedge to ensure DUT has sampled the data
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            // Deassert on negedge after ack is observed
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Set date via Wishbone and wait for DUT to latch the new values
    task automatic set_date;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        reg [31:0]   wb_val;
        begin
            wb_val = {year, month, day};
            wb_write(wb_val);
            // Wait two full clock cycles to ensure DUT has latched the new date
            // before any subsequent i_ppd pulse is applied.
            repeat(2) @(negedge i_clk);
        end
    endtask

    // Pulse i_ppd for one clock cycle
    task automatic pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
        end
    endtask

    // Read current date from DUT via Wishbone
    task automatic read_date;
        output [15:0] year;
        output [7:0]  month;
        output [7:0]  day;
        reg [31:0]    rd_val;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            rd_val = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
            year  = rd_val[31:16];
            month = rd_val[15:8];
            day   = rd_val[7:0];
        end
    endtask

    // Check that the DUT's internal last_day_of_month flag matches expected
    // We infer the flag by observing whether a ppd pulse increments the month.
    // If last_day_of_month is true, after ppd the month should increment and day become 1.
    // If false, after ppd the day should increment and month stay the same.
    task automatic check_last_day_of_month;
        input [15:0] year;
        input [7:0]  month;
        input [7:0]  day;
        input        expected_last_day;
        reg [15:0]   rd_year;
        reg [7:0]    rd_month;
        reg [7:0]    rd_day;
        begin
            // Set the date (includes synchronization delay)
            set_date(year, month, day);
            // Pulse ppd
            pulse_ppd();
            // Wait for DUT to process the ppd and stabilize
            repeat(2) @(negedge i_clk);
            // Read back
            read_date(rd_year, rd_month, rd_day);
            if (expected_last_day) begin
                // Month should have incremented (or year if December)
                if (month == 12) begin
                    if (rd_year != year + 1) begin
                        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Year did not increment on last day of December. Expected %0d, got %0d", year+1, rd_year);
                    end
                    if (rd_month != 1) begin
                        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month did not roll over to 1 on last day of December. Got %0d", rd_month);
                    end
                    if (rd_day != 1) begin
                        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not reset to 1 on last day of December. Got %0d", rd_day);
                    end
                end else begin
                    if (rd_month != month + 1) begin
                        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month did not increment on last day. Expected %0d, got %0d", month+1, rd_month);
                    end
                    if (rd_day != 1) begin
                        $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not reset to 1 on last day. Got %0d", rd_day);
                    end
                end
            end else begin
                // Not last day: day should increment, month unchanged
                if (rd_month != month) begin
                    $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month changed when not last day. Expected %0d, got %0d", month, rd_month);
                end
                if (rd_day != day + 1) begin
                    $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day did not increment correctly. Expected %0d, got %0d", day+1, rd_day);
                end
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
        repeat(5) @(negedge i_clk);

        // Scenario: january_last_day
        // January has 31 days, so day 31 is last day
        check_last_day_of_month(16'd2024, 8'd1, 8'd31, 1'b1);

        // Scenario: february_leap_last_day
        // 2024 is leap year, February has 29 days, day 29 is last day
        check_last_day_of_month(16'd2024, 8'd2, 8'd29, 1'b1);

        // Scenario: february_nonleap_last_day
        // 2023 is not leap year, February has 28 days, day 28 is last day
        check_last_day_of_month(16'd2023, 8'd2, 8'd28, 1'b1);

        // Scenario: april_last_day
        // April has 30 days, day 30 is last day
        check_last_day_of_month(16'd2024, 8'd4, 8'd30, 1'b1);

        // Scenario: december_last_day
        // December has 31 days, day 31 is last day
        check_last_day_of_month(16'd2024, 8'd12, 8'd31, 1'b1);

        // Scenario: invalid_month
        // For invalid month (e.g., 13), last_day_of_month should be 0
        // We set month=13, day=31, expect no month increment (flag=0)
        check_last_day_of_month(16'd2024, 8'd13, 8'd31, 1'b0);

        // Scenario: february_leap_not_last_day
        // 2024 leap year, February day 28 is not last day
        check_last_day_of_month(16'd2024, 8'd2, 8'd28, 1'b0);

        // Scenario: ordinary_non_last_day
        // March 15 is not last day
        check_last_day_of_month(16'd2024, 8'd3, 8'd15, 1'b0);

        // Additional corner: February non-leap day 29 should be invalid and treated as not last day
        // The spec says for February, last day is when r_day >= 29, or when not leap year and r_day == 28.
        // For non-leap year, day 29 is not last day (flag 0).
        check_last_day_of_month(16'd2023, 8'd2, 8'd29, 1'b0);

        // Additional corner: month with 31 days, day 30 is not last day
        check_last_day_of_month(16'd2024, 8'd1, 8'd30, 1'b0);

        // Additional corner: month with 30 days, day 29 is not last day
        check_last_day_of_month(16'd2024, 8'd4, 8'd29, 1'b0);

        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

endmodule
