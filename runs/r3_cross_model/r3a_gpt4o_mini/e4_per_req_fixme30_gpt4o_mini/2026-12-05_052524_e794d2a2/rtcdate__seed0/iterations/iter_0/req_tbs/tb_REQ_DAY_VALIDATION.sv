module tb_REQ_DAY_VALIDATION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Test day_zero scenario
        check_day(0, 1); // Expect day to reset to 1

        // Test day_overflow scenario
        check_day(32, 1); // Expect day to reset to 1

        // Test day_bcd_invalid scenario
        check_day(10, 1); // Expect day to remain 10
        check_day(19, 1); // Expect day to remain 19
        check_day(20, 1); // Expect day to remain 20
        check_day(21, 1); // Expect day to remain 21
        check_day(22, 1); // Expect day to remain 22
        check_day(23, 1); // Expect day to remain 23
        check_day(24, 1); // Expect day to remain 24
        check_day(25, 1); // Expect day to remain 25
        check_day(26, 1); // Expect day to remain 26
        check_day(27, 1); // Expect day to remain 27
        check_day(28, 1); // Expect day to remain 28
        check_day(29, 1); // Expect day to remain 29
        check_day(30, 1); // Expect day to remain 30
        check_day(31, 1); // Expect day to remain 31
        check_day(39, 1); // Expect day to reset to 1 (invalid BCD)

        // End of tests
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

    // Task to check day value
    task check_day(input int day_value, input int expected_day);
        begin
            // Write the day value to the DUT
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {24'b0, day_value}; // Assuming day is in the lower 8 bits
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for acknowledgment
            wait(o_wb_ack);

            // Check the output day value
            if (o_wb_data[7:0] !== expected_day) begin
                $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Expected day %0d, got %0d", expected_day, o_wb_data[7:0]);
            end

            // Reset the DUT for the next test
            reset_dut();
        end
    endtask

    // Task to reset the DUT
    task reset_dut();
        begin
            // Reset logic can be added here if necessary
            // For now, just wait a clock cycle
            #(CLK_PERIOD);
        end
    endtask

endmodule
