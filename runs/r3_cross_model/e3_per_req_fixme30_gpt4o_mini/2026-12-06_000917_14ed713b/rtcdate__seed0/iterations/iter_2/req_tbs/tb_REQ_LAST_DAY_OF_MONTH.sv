module tb_REQ_LAST_DAY_OF_MONTH;

    // Parameters for the DUT
    localparam CLK_PERIOD = 10; // Clock period in time units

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

    // Task to check last day of month
    task check_last_day(input int day, input int month, input int expected);
        begin
            // Set the date using Wishbone interface
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {16'b0, month, day}; // Assuming day is in lower 16 bits and month in upper 16 bits
            @(posedge i_clk); // Wait for clock edge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for acknowledgment with a timeout
            wait(o_wb_ack);
            #1; // Small delay to ensure output is stable

            // Check the last_day_of_month flag
            if (o_wb_data[0] !== expected) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Expected last_day_of_month for day=%0d, month=%0d to be %0d, got %0d", day, month, expected, o_wb_data[0]);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize signals
        i_ppd = 0;

        // Test January last day
        check_last_day(31, 1, 1); // January has 31 days

        // Test February last day in leap year
        check_last_day(29, 2, 1); // Leap year February has 29 days

        // Test February last day in non-leap year
        check_last_day(28, 2, 1); // Non-leap year February has 28 days

        // Test April last day
        check_last_day(30, 4, 1); // April has 30 days

        // Test December last day
        check_last_day(31, 12, 1); // December has 31 days

        // Test invalid month
        check_last_day(31, 0, 0); // Invalid month should not be last day

        // Test February leap year not last day
        check_last_day(27, 2, 0); // 27th February is not the last day in leap year

        // Test ordinary non-last day
        check_last_day(15, 3, 0); // 15th March is not the last day

        // If all checks pass
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

endmodule
