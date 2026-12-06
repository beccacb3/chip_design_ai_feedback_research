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
        #(CLK_PERIOD * 2);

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

        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test day incrementing
    task test_day_increment();
        // Initialize to January 1st
        set_date(1, 1, 2023);
        
        // Test normal day increment
        i_ppd = 1; #(CLK_PERIOD);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_day(2); // Expect day = 2
        i_ppd = 0; #(CLK_PERIOD);

        // Test day tens increment
        i_ppd = 1; #(CLK_PERIOD);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_day(3); // Expect day = 3
        i_ppd = 0; #(CLK_PERIOD);

        // Test last day reset
        set_date(31, 1, 2023); // Set to last day of January
        i_ppd = 1; #(CLK_PERIOD);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_day(1); // Expect day = 1 (reset)
        i_ppd = 0; #(CLK_PERIOD);
    endtask

    // Task to test month incrementing
    task test_month_increment();
        // Set to last day of January
        set_date(31, 1, 2023);
        i_ppd = 1; #(CLK_PERIOD);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_month(2); // Expect month = 2 (February)
        i_ppd = 0; #(CLK_PERIOD);
    endtask

    // Task to test year incrementing
    task test_year_increment();
        // Set to last day of December
        set_date(31, 12, 2023);
        i_ppd = 1; #(CLK_PERIOD);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_year(2024); // Expect year = 2024
        i_ppd = 0; #(CLK_PERIOD);
    endtask

    // Task to test last day of month
    task test_last_day_of_month();
        // Test for February in leap year
        set_date(29, 2, 2024);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_last_day_of_month(1); // Expect last_day_of_month = 1
        // Test for February in non-leap year
        set_date(28, 2, 2023);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_last_day_of_month(1); // Expect last_day_of_month = 1
    endtask

    // Task to test last day of year
    task test_last_day_of_year();
        // Set to last day of December
        set_date(31, 12, 2023);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_last_day_of_year(1); // Expect last_day_of_year = 1
    endtask

    // Task to test leap year calculation
    task test_leap_year_calculation();
        set_date(1, 1, 2024);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_leap_year(1); // Expect leap year = 1
        set_date(1, 1, 2023);
        #(CLK_PERIOD); // Allow time for DUT to process
        check_leap_year(0); // Expect leap year = 0
    endtask

    // Task to test day validation
    task test_day_validation();
        set_date(0, 1, 2023); // Invalid day
        #(CLK_PERIOD); // Allow time for DUT to process
        check_day(1); // Expect day = 1
        set_date(32, 1, 2023); // Invalid day
        #(CLK_PERIOD); // Allow time for DUT to process
        check_day(1); // Expect day = 1
    endtask

    // Task to test month validation
    task test_month_validation();
        set_date(1, 0, 2023); // Invalid month
        #(CLK_PERIOD); // Allow time for DUT to process
        check_month(1); // Expect month = 1
        set_date(1, 13, 2023); // Invalid month
        #(CLK_PERIOD); // Allow time for DUT to process
        check_month(1); // Expect month = 1
    endtask

    // Task to test year BCD validation
    task test_year_bcd_validation();
        set_date(1, 1, 10000); // Invalid year
        #(CLK_PERIOD); // Allow time for DUT to process
        check_year(0); // Expect year = 0
    endtask

    // Task to test Wishbone write
    task test_wishbone_write();
        // Write valid day, month, year
        write_wishbone(15, 5, 2023);
        check_day(15);
        check_month(5);
        check_year(2023);
    endtask

    // Task to test Wishbone read
    task test_wishbone_read();
        // Read current date
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #(CLK_PERIOD);
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment not asserted [REQ_WISHBONE_READ]");
        i_wb_cyc = 0;
        i_wb_stb = 0;
        #(CLK_PERIOD);
    endtask

    // Helper tasks
    task set_date(input int day, input int month, input int year);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {year[15:0], month[4:0], day[5:0]};
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
    endtask

    task write_wishbone(input int day, input int month, input int year);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {year[15:0], month[4:0], day[5:0]};
        #(CLK_PERIOD);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        #(CLK_PERIOD);
    endtask

    task check_day(input int expected);
        // Check the day output
        if (o_wb_data[5:0] != expected) $fatal(1, "FAIL: Day mismatch [REQ_DAY_INCREMENT]");
    endtask

    task check_month(input int expected);
        // Check the month output
        if (o_wb_data[12:8] != expected) $fatal(1, "FAIL: Month mismatch [REQ_MONTH_INCREMENT]");
    endtask

    task check_year(input int expected);
        // Check the year output
        if (o_wb_data[29:16] != expected) $fatal(1, "FAIL: Year mismatch [REQ_YEAR_INCREMENT]");
    endtask

    task check_last_day_of_month(input int expected);
        // Check last_day_of_month flag
        if (expected != (o_wb_data[31:30] == 2'b01)) $fatal(1, "FAIL: Last day of month mismatch [REQ_LAST_DAY_OF_MONTH]");
    endtask

    task check_last_day_of_year(input int expected);
        // Check last_day_of_year flag
        if (expected != (o_wb_data[31:30] == 2'b10)) $fatal(1, "FAIL: Last day of year mismatch [REQ_LAST_DAY_OF_YEAR]");
    endtask

    task check_leap_year(input int expected);
        // Check is_leap_year flag
        if (expected != (o_wb_data[31:30] == 2'b11)) $fatal(1, "FAIL: Leap year mismatch [REQ_LEAP_YEAR_CALCULATION]");
    endtask

endmodule
