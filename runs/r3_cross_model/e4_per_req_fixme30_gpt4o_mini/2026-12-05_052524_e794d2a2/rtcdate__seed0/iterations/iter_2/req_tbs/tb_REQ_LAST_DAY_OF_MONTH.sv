module tb_REQ_LAST_DAY_OF_MONTH;

    // Parameters for the DUT
    parameter CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [31:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;

    // Instantiate the DUT
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
    end

    // Task to write date and check last day of month
    task check_last_day(input int day, input int month, input int expected);
        begin
            // Set the date
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {16'b0, month, day}; // Assuming {year, month, day} format
            @(posedge i_clk); // Wait for clock edge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for acknowledgment
            @(posedge o_wb_ack);

            // Check last_day_of_month flag
            if (expected !== (o_wb_data[31:0] == {16'b0, month, day} ? 1 : 0)) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Expected last_day_of_month = %0d, got %0d for day=%0d, month=%0d", expected, (o_wb_data[31:0] == {16'b0, month, day} ? 1 : 0), day, month);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Allow DUT to settle
        @(posedge i_clk);

        // Test cases
        // January last day
        check_last_day(31, 1, 1); // January has 31 days

        // February leap year last day
        check_last_day(29, 2, 1); // Leap year February has 29 days

        // February non-leap year last day
        check_last_day(28, 2, 1); // Non-leap year February has 28 days

        // April last day
        check_last_day(30, 4, 1); // April has 30 days

        // December last day
        check_last_day(31, 12, 1); // December has 31 days

        // Invalid month
        check_last_day(31, 13, 0); // Invalid month should not be last day

        // February leap year not last day
        check_last_day(27, 2, 0); // 27th February is not the last day in leap year

        // Ordinary non-last day
        check_last_day(15, 3, 0); // 15th March is not the last day

        // All tests passed
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

endmodule
