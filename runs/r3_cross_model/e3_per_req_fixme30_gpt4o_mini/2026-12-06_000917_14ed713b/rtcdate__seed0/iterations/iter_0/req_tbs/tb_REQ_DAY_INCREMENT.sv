module tb_REQ_DAY_INCREMENT;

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

        // Wait for DUT to stabilize
        #(CLK_PERIOD);

        // Test normal day increment
        test_normal_day_increment();

        // Test day tens increment
        test_day_tens_increment();

        // Test last day reset
        test_last_day_reset();

        // If all tests pass
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

    // Task to test normal day increment
    task test_normal_day_increment;
        reg [5:0] expected_day;
        begin
            // Set initial date to 1st of the month
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {24'b0, 1}; // Set day to 1
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Increment day
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 2; // Expect day to be 2
            check_day(expected_day);

            // Increment day again
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 3; // Expect day to be 3
            check_day(expected_day);
        end
    endtask

    // Task to test day tens increment
    task test_day_tens_increment;
        reg [5:0] expected_day;
        begin
            // Set initial date to 29th of the month
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {24'b0, 29}; // Set day to 29
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Increment day to 30
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 30; // Expect day to be 30
            check_day(expected_day);

            // Increment day to 31
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 31; // Expect day to be 31
            check_day(expected_day);

            // Increment day to reset to 1 (next month)
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 1; // Expect day to reset to 1
            check_day(expected_day);
        end
    endtask

    // Task to test last day reset
    task test_last_day_reset;
        reg [5:0] expected_day;
        begin
            // Set initial date to 31st of December
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {24'b0, 31}; // Set day to 31
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Increment day to reset to 1 (next year)
            i_ppd = 1; // Assert pulse per day
            #(CLK_PERIOD);
            i_ppd = 0; // Deassert pulse

            expected_day = 1; // Expect day to reset to 1
            check_day(expected_day);
        end
    endtask

    // Function to check the day output
    function void check_day(input [5:0] expected_day);
        begin
            // Wait for the output to settle
            #(CLK_PERIOD);
            if (o_wb_data[5:0] !== expected_day) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Expected day %0d, got %0d", expected_day, o_wb_data[5:0]);
            end
        end
    endfunction

endmodule
