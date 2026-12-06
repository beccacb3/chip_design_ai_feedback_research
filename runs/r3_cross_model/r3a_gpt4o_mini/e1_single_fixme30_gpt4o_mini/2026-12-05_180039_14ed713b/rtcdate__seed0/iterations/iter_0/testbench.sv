module tb_rtcdate;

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

        // Test 1: Check initial date (should be 1st Jan 1970)
        check_date(1, 1, 1970);

        // Test 2: Increment day
        i_ppd = 1; // Assert pulse per day
        #(CLK_PERIOD);
        i_ppd = 0; // Deassert pulse
        check_date(2, 1, 1970); // Check if day incremented

        // Test 3: End of month (January)
        repeat(30) begin
            i_ppd = 1;
            #(CLK_PERIOD);
            i_ppd = 0;
            #(CLK_PERIOD);
        end
        check_date(1, 2, 1970); // Check if month incremented

        // Test 4: End of year (December)
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {8'd31, 8'd12, 8'd1969}; // Set to 31 Dec 1969
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
        check_date(31, 12, 1969); // Check set date

        // Increment to new year
        i_ppd = 1;
        #(CLK_PERIOD);
        i_ppd = 0;
        check_date(1, 1, 1970); // Check if year incremented

        // Test 5: Leap year check (February)
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {8'd29, 8'd2, 8'd2020}; // Set to 29 Feb 2020 (leap year)
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
        check_date(29, 2, 2020); // Check set date

        // Increment to March
        i_ppd = 1;
        #(CLK_PERIOD);
        i_ppd = 0;
        check_date(1, 3, 2020); // Check if month incremented

        // Test 6: Invalid date correction (e.g., 31 April)
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {8'd31, 8'd4, 8'd2021}; // Set to 31 Apr 2021
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
        check_date(1, 5, 2021); // Check if corrected to 1 May 2021

        // Test 7: Check for non-leap year (Feb 2021)
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {8'd28, 8'd2, 8'd2021}; // Set to 28 Feb 2021
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
        check_date(28, 2, 2021); // Check set date

        // Increment to March
        i_ppd = 1;
        #(CLK_PERIOD);
        i_ppd = 0;
        check_date(1, 3, 2021); // Check if month incremented

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to check the date
    task check_date(input int expected_day, input int expected_month, input int expected_year);
        // Wait for the output to settle
        #(CLK_PERIOD);
        if (o_wb_data[31:24] !== expected_day) begin
            $fatal(1, "FAIL: Expected day %0d, got %0d", expected_day, o_wb_data[31:24]);
        end
        if (o_wb_data[23:16] !== expected_month) begin
            $fatal(1, "FAIL: Expected month %0d, got %0d", expected_month, o_wb_data[23:16]);
        end
        if (o_wb_data[15:0] !== expected_year) begin
            $fatal(1, "FAIL: Expected year %0d, got %0d", expected_year, o_wb_data[15:0]);
        end
    endtask

endmodule
