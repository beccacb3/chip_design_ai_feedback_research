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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Wishbone read task: returns 32-bit read data
    task wb_read;
        output [31:0] rdata;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            // Sample data while ack is asserted
            rdata = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Pulse i_ppd for one clock cycle
    task pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Set date via Wishbone writes: day, month, year
    task set_date;
        input [4:0]  day;
        input [3:0]  month;
        input [15:0] year;
        reg [31:0] wdata;
        begin
            // Pack: {year[15:0], month[3:0], day[4:0]} into lower bits
            wdata = {16'd0, year[15:0], month[3:0], day[4:0]};
            wb_write(wdata);
        end
    endtask

    // Check last_day_of_month flag indirectly by observing date rollover
    task check_last_day_behavior;
        input [4:0]  init_day;
        input [3:0]  init_month;
        input [15:0] init_year;
        input        expect_rollover; // 1 if we expect day->1 and month increment
        input [4:0]  expected_next_day;
        input [3:0]  expected_next_month;
        input [15:0] expected_next_year;
        reg [31:0] rdata;
        reg [4:0]  rd_day;
        reg [3:0]  rd_mon;
        reg [15:0] rd_year;
        begin
            set_date(init_day, init_month, init_year);
            pulse_ppd();

            // Read back date via Wishbone read
            wb_read(rdata);

            // Extract fields: o_wb_data format is {year[15:0], month[3:0], day[4:0]}
            // Packed into 32 bits: bits [4:0]=day, [9:6]=month, [25:10]=year
            rd_day  = rdata[4:0];
            rd_mon  = rdata[9:6];
            rd_year = rdata[25:10];

            // Check results
            if (rd_day !== expected_next_day) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Day mismatch. Expected %0d, got %0d",
                       expected_next_day, rd_day);
            end
            if (rd_mon !== expected_next_month) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Month mismatch. Expected %0d, got %0d",
                       expected_next_month, rd_mon);
            end
            if (rd_year !== expected_next_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Year mismatch. Expected %0d, got %0d",
                       expected_next_year, rd_year);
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
        i_wb_data = 32'd0;

        // Wait for reset-like stabilization
        repeat(5) @(negedge i_clk);

        // Scenario: january_last_day
        // January has 31 days, so day 31 should be last day
        check_last_day_behavior(5'd31, 4'd1, 16'd2023, 1'b1, 5'd1, 4'd2, 16'd2023);

        // Scenario: february_leap_last_day
        // Leap year (2024 divisible by 4, not century), February has 29 days
        check_last_day_behavior(5'd29, 4'd2, 16'd2024, 1'b1, 5'd1, 4'd3, 16'd2024);

        // Scenario: february_nonleap_last_day
        // Non-leap year (2023), February has 28 days
        check_last_day_behavior(5'd28, 4'd2, 16'd2023, 1'b1, 5'd1, 4'd3, 16'd2023);

        // Scenario: april_last_day
        // April has 30 days
        check_last_day_behavior(5'd30, 4'd4, 16'd2023, 1'b1, 5'd1, 4'd5, 16'd2023);

        // Scenario: december_last_day
        // December has 31 days, rollover to next year
        check_last_day_behavior(5'd31, 4'd12, 16'd2023, 1'b1, 5'd1, 4'd1, 16'd2024);

        // Scenario: invalid_month
        // Month 13 is invalid, last_day_of_month should be 0, no rollover
        check_last_day_behavior(5'd31, 4'd13, 16'd2023, 1'b0, 5'd31, 4'd13, 16'd2023);

        // Scenario: february_leap_not_last_day
        // Leap year, day 28 is not last day (29 is last)
        check_last_day_behavior(5'd28, 4'd2, 16'd2024, 1'b0, 5'd29, 4'd2, 16'd2024);

        // Scenario: ordinary_non_last_day
        // March 15 is not last day
        check_last_day_behavior(5'd15, 4'd3, 16'd2023, 1'b0, 5'd16, 4'd3, 16'd2023);

        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

endmodule
