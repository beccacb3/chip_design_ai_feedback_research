module tb_rtcdate;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in ns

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
        i_wb_data = 32'h0;

        // Wait for DUT to stabilize
        #(CLK_PERIOD * 2);

        // Initialize to a known state: January 1, 2023
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'h3}; // Year 2023
        write_wishbone();
        i_wb_data = {6'h0, 4'h1, 6'h0, 4'h1}; // January 1
        write_wishbone();

        // Test cases
        test_day_increment();
        test_month_increment();
        test_year_increment();
        test_last_day_of_month();
        test_last_day_of_year();
        test_leap_year_calculation();
        test_day_validation();
        test_month_validation();
        test_year_bcd_validation();
        test_wishbone_write();
        test_wishbone_read();

        // Finish simulation
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test day incrementing
    task test_day_increment();
        // Normal day increment
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_day(1); // Expect day = 1

        // Increment day to 31
        repeat(30) begin
            i_ppd = 1; #(CLK_PERIOD);
            i_ppd = 0; #(CLK_PERIOD);
            #(CLK_PERIOD); // Wait for DUT to process
        end
        check_day(31); // Expect day = 31

        // Last day of month reset
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_day(1); // Expect day = 1
    endtask

    // Task to test month incrementing
    task test_month_increment();
        // Set to December 31
        i_wb_data = {6'h0, 4'h12, 6'h0, 4'h31}; // December
        write_wishbone();

        // Increment day to 31
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_month(1); // Expect month = 1 (January)
    endtask

    // Task to test year incrementing
    task test_year_increment();
        // Set to December 31, 2023
        i_wb_data = {6'h0, 4'h12, 6'h0, 4'h31}; // December
        write_wishbone();
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'h3}; // Year 2023
        write_wishbone();

        // Increment day to 31
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(2024); // Expect year = 2024
    endtask

    // Task to test last day of month
    task test_last_day_of_month();
        // Set to February 28
        i_wb_data = {6'h0, 4'h2, 6'h0, 4'h28}; // February
        write_wishbone();
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_day(1); // Expect day = 1 (March 1)
    endtask

    // Task to test last day of year
    task test_last_day_of_year();
        // Set to December 31
        i_wb_data = {6'h0, 4'h12, 6'h0, 4'h31}; // December
        write_wishbone();
        i_ppd = 1; #(CLK_PERIOD);
        i_ppd = 0; #(CLK_PERIOD);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(2024); // Expect year = 2024
    endtask

    // Task to test leap year calculation
    task test_leap_year_calculation();
        // Set to 2024 (leap year)
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'h4}; // Year 2024
        write_wishbone();
        check_leap_year(1); // Expect leap year = 1

        // Set to 2023 (non-leap year)
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'h3}; // Year 2023
        write_wishbone();
        check_leap_year(0); // Expect leap year = 0
    endtask

    // Task to test day validation
    task test_day_validation();
        // Set invalid day
        i_wb_data = {6'h0, 4'h2, 6'h0, 4'h32}; // Invalid day
        write_wishbone();
        check_day(1); // Expect day = 1
    endtask

    // Task to test month validation
    task test_month_validation();
        // Set invalid month
        i_wb_data = {6'h0, 4'h13, 6'h0, 4'h1}; // Invalid month
        write_wishbone();
        check_month(1); // Expect month = 1
    endtask

    // Task to test year BCD validation
    task test_year_bcd_validation();
        // Set invalid year
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'hA}; // Invalid year
        write_wishbone();
        check_year(0); // Expect year = 0
    endtask

    // Task to test Wishbone write
    task test_wishbone_write();
        // Write valid day, month, year
        i_wb_data = {4'h2, 4'h0, 4'h2, 4'h1}; // Year 2021
        write_wishbone();
        check_year(2021); // Expect year = 2021
    endtask

    // Task to test Wishbone read
    task test_wishbone_read();
        // Trigger read operation
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        check_read(); // Check read values
    endtask

    // Helper tasks for checking values
    task check_day(input int expected_day);
        if (o_wb_data[5:0] !== expected_day) begin
            $fatal(1, "FAIL: Expected day %0d, got %0d [REQ_DAY_INCREMENT]", expected_day, o_wb_data[5:0]);
        end
    endtask

    task check_month(input int expected_month);
        if (o_wb_data[12:8] !== expected_month) begin
            $fatal(1, "FAIL: Expected month %0d, got %0d [REQ_MONTH_INCREMENT]", expected_month, o_wb_data[12:8]);
        end
    endtask

    task check_year(input int expected_year);
        if (o_wb_data[29:16] !== expected_year) begin
            $fatal(1, "FAIL: Expected year %0d, got %0d [REQ_YEAR_INCREMENT]", expected_year, o_wb_data[29:16]);
        end
    endtask

    task check_leap_year(input int expected_leap);
        if (dut.is_leap_year !== expected_leap) begin
            $fatal(1, "FAIL: Expected leap year %0d, got %0d [REQ_LEAP_YEAR_CALCULATION]", expected_leap, dut.is_leap_year);
        end
    endtask

    task write_wishbone();
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
    endtask

    task check_read();
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL: Read operation not acknowledged [REQ_WISHBONE_READ]");
        end
        // Check the output data format
        if (o_wb_data !== {2'h0, dut.r_year, 3'h0, dut.r_mon, 2'h0, dut.r_day}) begin
            $fatal(1, "FAIL: Read data mismatch [REQ_WISHBONE_READ]");
        end
    endtask

endmodule
