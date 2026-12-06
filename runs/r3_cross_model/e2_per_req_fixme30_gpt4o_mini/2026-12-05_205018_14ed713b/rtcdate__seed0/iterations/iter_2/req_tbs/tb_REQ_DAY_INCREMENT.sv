module tb_REQ_DAY_INCREMENT;

    // Parameters for the testbench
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

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for DUT to stabilize
        #(CLK_PERIOD * 2);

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
        integer expected_day;
        begin
            // Set initial date to 1st day of the month
            write_date(1, 1, 2023);
            expected_day = 2; // Correct expected value after increment

            // Pulse i_ppd to increment day
            i_ppd = 1; #(CLK_PERIOD); i_ppd = 0; #(CLK_PERIOD);
            #(CLK_PERIOD); // Wait for DUT to update
            check_day(expected_day);
        end
    endtask

    // Task to test day tens increment
    task test_day_tens_increment;
        integer expected_day;
        begin
            // Set initial date to 29th day of February in a non-leap year
            write_date(29, 2, 2023);
            expected_day = 1; // Should roll over to 1st March

            // Pulse i_ppd to increment day
            i_ppd = 1; #(CLK_PERIOD); i_ppd = 0; #(CLK_PERIOD);
            #(CLK_PERIOD); // Wait for DUT to update
            check_day(expected_day);
        end
    endtask

    // Task to test last day reset
    task test_last_day_reset;
        integer expected_day;
        begin
            // Set initial date to 31st day of January
            write_date(31, 1, 2023);
            expected_day = 1; // Should roll over to 1st February

            // Pulse i_ppd to increment day
            i_ppd = 1; #(CLK_PERIOD); i_ppd = 0; #(CLK_PERIOD);
            #(CLK_PERIOD); // Wait for DUT to update
            check_day(expected_day);
        end
    endtask

    // Task to write date via Wishbone interface
    task write_date(input integer day, input integer month, input integer year);
        begin
            // Prepare the data in the format expected by the DUT
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, month, day}; // Assuming the DUT expects year, month, day in this order
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to check the current day output
    task check_day(input integer expected_day);
        integer actual_day;
        begin
            // Read the output data from the DUT
            actual_day = o_wb_data[3:0]; // Assuming the day is in the lower 4 bits
            if (actual_day !== expected_day) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Expected day %0d, got %0d", expected_day, actual_day);
            end
        end
    endtask

endmodule
