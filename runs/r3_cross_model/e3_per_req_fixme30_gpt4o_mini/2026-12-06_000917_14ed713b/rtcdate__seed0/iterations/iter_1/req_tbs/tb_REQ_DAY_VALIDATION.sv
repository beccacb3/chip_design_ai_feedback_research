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

        // Test day_zero
        check_day(0, 1); // Expect day to reset to 1

        // Test day_overflow
        check_day(32, 1); // Expect day to reset to 1

        // Test day_bcd_invalid
        check_day(10, 1); // Expect day to reset to 1 (BCD invalid)

        // If all checks pass
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

    // Task to check day validation
    task check_day(input int day_value, input int expected_day);
        begin
            // Write the day value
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

            // Wait for the next clock cycle to allow DUT to process
            #(CLK_PERIOD);

            // Check the output day value
            if (o_wb_data[7:0] !== expected_day) begin
                $fatal(1, "FAIL: [REQ_DAY_VALIDATION] day_value=%0d, expected_day=%0d, got=%0d", day_value, expected_day, o_wb_data[7:0]);
            end
        end
    endtask

endmodule
