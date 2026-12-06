module tb_rtcdate;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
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

        // Set initial date
        set_date(1, 1, 2023);

        // Run tests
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
        // Test normal day increment
        i_ppd = 1; #(CLK_PERIOD);
        check_day(2, 1, 2023); // Day should increment to 2

        // Test last day reset
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 2, 2023); // Day should reset to 1, Month should increment
    endtask

    // Task to test month incrementing
    task test_month_increment();
        // Set date to end of December
        set_date(31, 12, 2023);
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 1, 2024); // Day should reset to 1, Month should increment
    endtask

    // Task to test year incrementing
    task test_year_increment();
        // Set date to end of year
        set_date(31, 12, 2024);
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 1, 2025); // Year should increment
    endtask

    // Task to test last day of month
    task test_last_day_of_month();
        // Test for February in leap year
        set_date(29, 2, 2024);
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 3, 2024); // Should increment to March 1

        // Test for February in non-leap year
        set_date(28, 2, 2023);
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 3, 2023); // Should increment to March 1
    endtask

    // Task to test last day of year
    task test_last_day_of_year();
        // Set date to December 31
        set_date(31, 12, 2023);
        i_ppd = 1; #(CLK_PERIOD);
        check_day(1, 1, 2024); // Year should increment
    endtask

    // Task to test leap year calculation
    task test_leap_year_calculation();
        // Test leap year
        set_date(1, 1, 2024);
        check_leap_year(1); // Should be leap year

        // Test non-leap year
        set_date(1, 1, 2023);
        check_leap_year(0); // Should not be leap year
    endtask

    // Task to test day validation
    task test_day_validation();
        // Invalid day
        set_date(0, 1, 2023);
        check_day(1, 1, 2023); // Should reset to 1

        set_date(32, 1, 2023);
        check_day(1, 1, 2023); // Should reset to 1
    endtask

    // Task to test month validation
    task test_month_validation();
        // Invalid month
        set_date(1, 0, 2023);
        check_day(1, 1, 2023); // Should reset to 1

        set_date(1, 13, 2023);
        check_day(1, 1, 2023); // Should reset to 1
    endtask

    // Task to test year BCD validation
    task test_year_bcd_validation();
        // Invalid year
        set_date(1, 1, 2023);
        i_wb_data = {4'b0000, 4'b0000, 4'b0000, 4'b1010}; // Invalid year
        write_year();
        check_year(0); // Should reset to 0
    endtask

    // Task to test Wishbone write
    task test_wishbone_write();
        // Write valid day, month, year
        write_date(15, 5, 2023);
        check_day(15, 5, 2023);
    endtask

    // Task to test Wishbone read
    task test_wishbone_read();
        // Read current date
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        check_read_date(15, 5, 2023); // Should match written date
    endtask

    // Helper tasks
    task set_date(input int day, input int month, input int year);
        i_wb_data = {year[3:0], month[3:0], day[5:0]};
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;

        // Validate year after setting date
        if (year == 0) begin
            year = 2023; // Reset to a valid year if zero
            i_wb_data = {year[3:0], month[3:0], day[5:0]};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
        end
    endtask

    task write_year();
        i_wb_data = 32'hFF00FF00; // Disable day and month
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
    endtask

    task write_date(input int day, input int month, input int year);
        i_wb_data = {year[3:0], month[3:0], day[5:0]};
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
    endtask

    task check_day(input int expected_day, input int expected_month, input int expected_year);
        // Check the output day
        if (o_wb_data[5:0] !== expected_day || o_wb_data[12:8] !== expected_month || o_wb_data[29:16] !== expected_year) begin
            $fatal(1, "FAIL: Day check failed. Expected: %0d/%0d/%0d, Got: %0d/%0d/%0d", expected_day, expected_month, expected_year, o_wb_data[5:0], o_wb_data[12:8], o_wb_data[29:16]); // [REQ_DAY_INCREMENT]
        end
    endtask

    task check_year(input int expected_year);
        // Check the output year
        if (o_wb_data[29:16] !== expected_year) begin
            $fatal(1, "FAIL: Year check failed. Expected: %0d, Got: %0d", expected_year, o_wb_data[29:16]); // [REQ_YEAR_BCD_VALIDATION]
        end
    endtask

    task check_read_date(input int expected_day, input int expected_month, input int expected_year);
        if (o_wb_data[5:0] !== expected_day || o_wb_data[12:8] !== expected_month || o_wb_data[29:16] !== expected_year) begin
            $fatal(1, "FAIL: Read date check failed. Expected: %0d/%0d/%0d, Got: %0d/%0d/%0d", expected_day, expected_month, expected_year, o_wb_data[5:0], o_wb_data[12:8], o_wb_data[29:16]); // [REQ_WISHBONE_READ]
        end
    endtask

    task check_leap_year(input int expected);
        // Check leap year status
        if (expected && !dut.is_leap_year) begin
            $fatal(1, "FAIL: Expected leap year but got non-leap year."); // [REQ_LEAP_YEAR_CALCULATION]
        end else if (!expected && dut.is_leap_year) begin
            $fatal(1, "FAIL: Expected non-leap year but got leap year."); // [REQ_LEAP_YEAR_CALCULATION]
        end
    endtask

endmodule
