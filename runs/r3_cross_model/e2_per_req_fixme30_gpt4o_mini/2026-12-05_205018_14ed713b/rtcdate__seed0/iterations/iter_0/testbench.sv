`timescale 1ns/1ps

// ===== Requirement Group: REQ_DAY_INCREMENT =====
module tb_REQ_DAY_INCREMENT;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test normal day increment
    task test_normal_day_increment;
        integer expected_day;
        begin
            // Set initial date to 1st day of the month
            write_date(1, 1, 2023);
            expected_day = 2;

            // Pulse i_ppd to increment day
            i_ppd = 1; #(CLK_PERIOD); i_ppd = 0; #(CLK_PERIOD);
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Expected day %0d, got %0d", expected_day, actual_day); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_MONTH_INCREMENT =====
module tb_REQ_MONTH_INCREMENT;
    reg __req_done = 1'b0;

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

        // Reset the DUT by setting initial date to December 31, 2023
        set_date(31, 12, 2023);
        
        // Test month increment on last day of month
        check_month_increment(31, 12, 2023, 1, 1, 2024); // December to January
        check_month_increment(30, 4, 2023, 1, 5, 2023); // April to May
        check_month_increment(31, 1, 2023, 1, 2, 2023); // January to February
        check_month_increment(28, 2, 2024, 1, 3, 2024); // Leap year February to March
        check_month_increment(29, 2, 2024, 1, 3, 2024); // Leap year February to March

        // End of tests
        $display("PASS: [REQ_MONTH_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to set the date via Wishbone interface
    task set_date(input int day, input int month, input int year);
        begin
            // Prepare the data to write
            i_wb_data = {year, month, day}; // Assuming the format is {year, month, day}
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to check month increment behavior
    task check_month_increment(input int day, input int month, input int year, 
                                input int expected_month, input int expected_day, input int expected_year);
        begin
            // Set the date
            set_date(day, month, year);
            // Pulse the i_ppd signal to increment the date
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk); // Wait for the next clock edge

            // Check the output date
            if (o_wb_data[31:16] !== expected_year) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected year %0d, got %0d", expected_year, o_wb_data[31:16]); end
            if (o_wb_data[15:8] !== expected_month) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected month %0d, got %0d", expected_month, o_wb_data[15:8]); end
            if (o_wb_data[7:0] !== expected_day) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected day %0d, got %0d", expected_day, o_wb_data[7:0]); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_YEAR_INCREMENT =====
module tb_REQ_YEAR_INCREMENT;
    reg __req_done = 1'b0;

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

        // Test year increment scenarios
        test_year_increment();

        // End simulation
        $display("PASS: [REQ_YEAR_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test year incrementing
    task test_year_increment();
        // Test case for year ones increment
        set_date(2023, 12, 31); // Set to December 31, 2023
        trigger_ppd(); // Trigger pulse to increment
        check_year(2024); // Check if year incremented to 2024

        // Test case for year tens increment
        set_date(2099, 12, 31); // Set to December 31, 2099
        trigger_ppd(); // Trigger pulse to increment
        check_year(2100); // Check if year incremented to 2100

        // Test case for year hundreds increment
        set_date(2999, 12, 31); // Set to December 31, 2999
        trigger_ppd(); // Trigger pulse to increment
        check_year(3000); // Check if year incremented to 3000

        // Test case for year thousands increment
        set_date(3999, 12, 31); // Set to December 31, 3999
        trigger_ppd(); // Trigger pulse to increment
        check_year(4000); // Check if year incremented to 4000
    endtask

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        begin
            // Prepare the data to write
            i_wb_data = {year[15:0], month[3:0], day[3:0]}; // Assuming year is 16 bits, month and day are 4 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0; // Reset control signals
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to trigger the pulse-per-day signal
    task trigger_ppd();
        begin
            i_ppd = 1; // Assert pulse
            #(CLK_PERIOD); // Wait for a clock cycle
            i_ppd = 0; // Deassert pulse
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to check the year value
    task check_year(input int expected_year);
        begin
            // Wait for the output to settle
            #(CLK_PERIOD);
            // Check the output year
            if (o_wb_data[31:0] !== {expected_year[15:0]}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected year %0d, got %0d", expected_year, o_wb_data[31:0]); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_LAST_DAY_OF_MONTH =====
module tb_REQ_LAST_DAY_OF_MONTH;
    reg __req_done = 1'b0;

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

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Test scenarios
        test_last_day_of_month();
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test last day of month scenarios
    task test_last_day_of_month();
        // January last day
        set_date(31, 1, 2023);
        check_last_day(1);

        // February leap year last day
        set_date(29, 2, 2024);
        check_last_day(1);

        // February non-leap year last day
        set_date(28, 2, 2023);
        check_last_day(1);

        // April last day
        set_date(30, 4, 2023);
        check_last_day(1);

        // December last day
        set_date(31, 12, 2023);
        check_last_day(1);

        // Invalid month
        set_date(31, 13, 2023);
        check_last_day(0);

        // February leap year not last day
        set_date(27, 2, 2024);
        check_last_day(0);

        // Ordinary non-last day
        set_date(15, 3, 2023);
        check_last_day(0);
    endtask

    // Task to set the date via Wishbone interface
    task set_date(input int day, input int month, input int year);
        begin
            i_wb_data = {year, month, day}; // Assuming format: {year, month, day}
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to check last day of month flag
    task check_last_day(input bit expected);
        begin
            @(posedge i_clk); // Wait for clock edge
            if (expected !== (o_wb_data[0])) begin // Assuming last_day_of_month is bit 0 of o_wb_data
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Expected last_day_of_month = %0d, got %0d", expected, o_wb_data[0]); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_LAST_DAY_OF_YEAR =====
module tb_REQ_LAST_DAY_OF_YEAR;
    reg __req_done = 1'b0;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 12;
    localparam INITIAL_DAY = 31;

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
        #(CLK_PERIOD);

        // Test case 1: Set date to December 31st
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);
        check_last_day_of_year(1); // Expect last_day_of_year to be asserted

        // Test case 2: Set date to January 1st
        set_date(INITIAL_YEAR, 1, 1);
        check_last_day_of_year(0); // Expect last_day_of_year to be deasserted

        // Test case 3: Set date to December 30th
        set_date(INITIAL_YEAR, INITIAL_MONTH, 30);
        check_last_day_of_year(0); // Expect last_day_of_year to be deasserted

        // Test case 4: Set date to December 31st again
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);
        check_last_day_of_year(1); // Expect last_day_of_year to be asserted

        // End of tests
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        begin
            // Prepare the data to write (assuming format: [year, month, day])
            i_wb_data = {year, month, day};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation

            // Wait for acknowledgment
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Write operation not acknowledged"); end
            end

            // Clear signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for next clock edge
            @(posedge i_clk);
        end
    endtask

    // Task to check the last_day_of_year flag
    task check_last_day_of_year(input bit expected);
        begin
            // Wait for the next clock edge to sample the output
            @(posedge i_clk);
            if (expected !== dut.last_day_of_year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Expected last_day_of_year = %0d, got %0d", expected, dut.last_day_of_year); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_LEAP_YEAR_CALCULATION =====
module tb_REQ_LEAP_YEAR_CALCULATION;
    reg __req_done = 1'b0;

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
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Task to write to the DUT
    task write_date(input [31:0] date);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = date;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to read from the DUT
    task read_date(output [31:0] date);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
            date = o_wb_data; // Capture the output data
        end
    endtask

    // Test procedure
    initial begin
        // Test cases for leap year calculation
        // Test non-leap year (2021)
        write_date(32'h000007E5); // Set year to 2021
        read_date(i_wb_data);
        if (i_wb_data[0] !== 0) // Check is_leap_year
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] 2021 should not be a leap year"); end

        // Test leap year (2020)
        write_date(32'h000007E4); // Set year to 2020
        read_date(i_wb_data);
        if (i_wb_data[0] !== 1) // Check is_leap_year
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] 2020 should be a leap year"); end

        // Test century non-leap year (1900)
        write_date(32'h0000078C); // Set year to 1900
        read_date(i_wb_data);
        if (i_wb_data[0] !== 0) // Check is_leap_year
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] 1900 should not be a leap year"); end

        // Test century leap year (2000)
        write_date(32'h000007D0); // Set year to 2000
        read_date(i_wb_data);
        if (i_wb_data[0] !== 1) // Check is_leap_year
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] 2000 should be a leap year"); end

        // End of tests
        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DAY_VALIDATION =====
module tb_REQ_DAY_VALIDATION;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check day validation
    task check_day(input int day_input, input int expected_day);
        begin
            // Write the day value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = day_input;
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for acknowledgment
            wait(o_wb_ack);

            // Check the output day value
            if (o_wb_data[7:0] != expected_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_VALIDATION] day_input=%0d, expected_day=%0d, got=%0d", day_input, expected_day, o_wb_data[7:0]); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_MONTH_VALIDATION =====
module tb_REQ_MONTH_VALIDATION;
    reg __req_done = 1'b0;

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

        // Test month_zero
        check_month(0, 1); // Expect month to reset to 1

        // Test month_overflow
        check_month(13, 1); // Expect month to reset to 1

        // Test month_bcd_invalid
        check_month(10, 1); // Expect month to reset to 1 (BCD invalid)

        // If all checks pass
        $display("PASS: [REQ_MONTH_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check month validation
    task check_month(input int month_input, input int expected_month);
        begin
            // Write the month value
            i_wb_data = {24'b0, month_input}; // Assuming month is in the lower 8 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;

            // Wait for acknowledgment
            @(posedge o_wb_ack);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Sample the output after the write
            @(posedge i_clk);
            if (o_wb_data[7:0] !== expected_month) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_input=%0d, expected_month=%0d, got=%0d", month_input, expected_month, o_wb_data[7:0]); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_WISHBONE_WRITE =====
module tb_REQ_WISHBONE_WRITE;
    reg __req_done = 1'b0;

    // Parameters for the DUT
    localparam DAY_MASK = 6'h3F;      // Mask for day (bits [5:0])
    localparam MONTH_MASK = 5'h1F;     // Mask for month (bits [12:8])
    localparam YEAR_MASK = 14'h3FFF;   // Mask for year (bits [29:16])
    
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
        forever #5 i_clk = ~i_clk; // 10 time units clock period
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
        @(posedge i_clk);

        // Test cases
        write_and_check(6'd15, 5'd3, 14'd2023); // Valid write
        write_and_check(6'd0, 5'd4, 14'd2024);  // Valid write with year update
        write_and_check(6'd31, 5'd2, 14'd2025); // Valid write with day update
        write_and_check(6'd0, 5'd0, 14'd0);     // All disabled (0xFF)
        write_and_check(6'd0, 5'd4, 14'd0);     // Month disabled (0xFF)
        write_and_check(6'd15, 5'd0, 14'd0);    // Day disabled (0xFF)
        write_and_check(6'd0, 5'd0, 14'd0);     // All disabled (0xFF)

        // Final check
        $display("PASS: [REQ_WISHBONE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform write and check
    task write_and_check(input logic [5:0] day, input logic [4:0] month, input logic [13:0] year);
        reg [31:0] expected_data;
        reg [31:0] read_data;

        // Prepare the write data
        expected_data = {year, month, day};

        // Start a write operation
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = expected_data;

        // Wait for acknowledgment
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Acknowledgment not received"); end
        end

        // End the write operation
        @(posedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;

        // Read back the data
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;

        // Wait for acknowledgment
        @(posedge i_clk);
        if (o_wb_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Acknowledgment not received on read"); end
        end

        // Read the output data
        read_data = o_wb_data;

        // Check if the read data matches expected data
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Read data mismatch. Expected: %h, Got: %h", expected_data, read_data); end
        end

        // End the read operation
        @(posedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
    endtask

endmodule

// ===== Requirement Group: REQ_WISHBONE_READ =====
module tb_REQ_WISHBONE_READ;
    reg __req_done = 1'b0;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 1;
    localparam INITIAL_DAY = 1;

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

        // Wait for a few clock cycles
        #(CLK_PERIOD * 2);

        // Set initial date using Wishbone write
        write_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Perform read operation
        read_date();

        // Check acknowledgment
        if (!o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Acknowledgment not asserted."); end
        end

        // Check stall signal
        if (o_wb_stall !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal should be deasserted."); end
        end

        // Check the output data format
        check_output_data(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // If all checks pass
        $display("PASS: [REQ_WISHBONE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to write date to the DUT
    task write_date(input int year, input int month, input int day);
        begin
            // Prepare the data in the expected format
            i_wb_data = {2'b0, year[15:0], 3'b0, month[3:0], 2'b0, day[3:0]};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation

            // Wait for a clock cycle
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0; // Reset write enable
            #(CLK_PERIOD);
        end
    endtask

    // Task to read date from the DUT
    task read_date();
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0; // Read operation

            // Wait for a clock cycle
            #(CLK_PERIOD);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to check the output data
    task check_output_data(input int year, input int month, input int day);
        reg [31:0] expected_data;
        begin
            expected_data = {2'b0, year[15:0], 3'b0, month[3:0], 2'b0, day[3:0]};
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_READ] Output data mismatch. Expected: %h, Got: %h", expected_data, o_wb_data); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_DAY_INCREMENT u_REQ_DAY_INCREMENT();
    tb_REQ_MONTH_INCREMENT u_REQ_MONTH_INCREMENT();
    tb_REQ_YEAR_INCREMENT u_REQ_YEAR_INCREMENT();
    tb_REQ_LAST_DAY_OF_MONTH u_REQ_LAST_DAY_OF_MONTH();
    tb_REQ_LAST_DAY_OF_YEAR u_REQ_LAST_DAY_OF_YEAR();
    tb_REQ_LEAP_YEAR_CALCULATION u_REQ_LEAP_YEAR_CALCULATION();
    tb_REQ_DAY_VALIDATION u_REQ_DAY_VALIDATION();
    tb_REQ_MONTH_VALIDATION u_REQ_MONTH_VALIDATION();
    tb_REQ_WISHBONE_WRITE u_REQ_WISHBONE_WRITE();
    tb_REQ_WISHBONE_READ u_REQ_WISHBONE_READ();

    initial begin
        wait (u_REQ_DAY_INCREMENT.__req_done && u_REQ_MONTH_INCREMENT.__req_done && u_REQ_YEAR_INCREMENT.__req_done && u_REQ_LAST_DAY_OF_MONTH.__req_done && u_REQ_LAST_DAY_OF_YEAR.__req_done && u_REQ_LEAP_YEAR_CALCULATION.__req_done && u_REQ_DAY_VALIDATION.__req_done && u_REQ_MONTH_VALIDATION.__req_done && u_REQ_WISHBONE_WRITE.__req_done && u_REQ_WISHBONE_READ.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
