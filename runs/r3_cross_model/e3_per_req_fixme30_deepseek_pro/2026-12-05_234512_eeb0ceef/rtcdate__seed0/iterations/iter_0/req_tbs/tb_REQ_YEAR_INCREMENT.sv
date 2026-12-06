module tb_REQ_YEAR_INCREMENT;

    // DUT signals
    logic i_clk;
    logic i_ppd;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [31:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [31:0] o_wb_data;

    // DUT instantiation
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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Wishbone write helper task
    task automatic wb_write(input logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Pulse i_ppd for one clock cycle
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd = 1'b1;
        @(negedge i_clk);
        i_ppd = 1'b0;
        @(negedge i_clk);
    endtask

    // Read current date via Wishbone
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Check year value matches expected BCD
    function automatic void check_year(input logic [15:0] expected, input string reason);
        logic [31:0] read_data;
        wb_read(read_data);
        // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
        if (read_data[31:16] !== expected) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Expected year=0x%04h, got 0x%04h",
                   reason, expected, read_data[31:16]);
        end
    endfunction

    // Set initial date via Wishbone
    task automatic set_date(input logic [15:0] year, input logic [7:0] month, input logic [7:0] day);
        logic [31:0] wdata;
        wdata = {year, month, day};
        wb_write(wdata);
    endtask

    // Test: year_ones_increment
    task automatic test_year_ones_increment();
        // Set date to Dec 31, year 0x2008 (BCD: 2 0 0 8)
        set_date(16'h2008, 8'h12, 8'h31);
        // Verify initial year
        check_year(16'h2008, "year_ones_increment initial");
        // Pulse ppd to increment to next year
        pulse_ppd();
        // Expected: 0x2009
        check_year(16'h2009, "year_ones_increment after ppd");
    endtask

    // Test: year_tens_increment
    task automatic test_year_tens_increment();
        // Set date to Dec 31, year 0x2099 (BCD: 2 0 9 9)
        set_date(16'h2099, 8'h12, 8'h31);
        check_year(16'h2099, "year_tens_increment initial");
        pulse_ppd();
        // Expected: 0x2100 (tens wraps 9->0, hundreds increments 0->1)
        check_year(16'h2100, "year_tens_increment after ppd");
    endtask

    // Test: year_hundreds_increment
    task automatic test_year_hundreds_increment();
        // Set date to Dec 31, year 0x2999 (BCD: 2 9 9 9)
        set_date(16'h2999, 8'h12, 8'h31);
        check_year(16'h2999, "year_hundreds_increment initial");
        pulse_ppd();
        // Expected: 0x3000 (hundreds wraps 9->0, thousands increments 2->3)
        check_year(16'h3000, "year_hundreds_increment after ppd");
    endtask

    // Test: year_thousands_increment
    task automatic test_year_thousands_increment();
        // Set date to Dec 31, year 0x9999 (BCD: 9 9 9 9)
        set_date(16'h9999, 8'h12, 8'h31);
        check_year(16'h9999, "year_thousands_increment initial");
        pulse_ppd();
        // Expected: 0x0000 (all digits wrap to 0)
        check_year(16'h0000, "year_thousands_increment after ppd");
    endtask

    // Test: year increment from non-leap year Feb 28 to Mar 1 (no year change)
    task automatic test_no_year_increment_feb28();
        // Set date to Feb 28, year 0x2023 (non-leap)
        set_date(16'h2023, 8'h02, 8'h28);
        check_year(16'h2023, "no_year_increment_feb28 initial");
        pulse_ppd();
        // Expected: year still 0x2023, month becomes 03, day 01
        check_year(16'h2023, "no_year_increment_feb28 after ppd");
    endtask

    // Test: year increment from leap year Feb 29 to Mar 1 (no year change)
    task automatic test_no_year_increment_feb29();
        // Set date to Feb 29, year 0x2024 (leap year)
        set_date(16'h2024, 8'h02, 8'h29);
        check_year(16'h2024, "no_year_increment_feb29 initial");
        pulse_ppd();
        // Expected: year still 0x2024
        check_year(16'h2024, "no_year_increment_feb29 after ppd");
    endtask

    // Test: year increment from Dec 31 non-century leap year
    task automatic test_year_increment_dec31_leap();
        // Set date to Dec 31, year 0x2024 (leap year)
        set_date(16'h2024, 8'h12, 8'h31);
        check_year(16'h2024, "year_increment_dec31_leap initial");
        pulse_ppd();
        // Expected: 0x2025
        check_year(16'h2025, "year_increment_dec31_leap after ppd");
    endtask

    // Test: year increment from Dec 31 century non-leap year
    task automatic test_year_increment_dec31_century();
        // Set date to Dec 31, year 0x2100 (century, not leap)
        set_date(16'h2100, 8'h12, 8'h31);
        check_year(16'h2100, "year_increment_dec31_century initial");
        pulse_ppd();
        // Expected: 0x2101
        check_year(16'h2101, "year_increment_dec31_century after ppd");
    endtask

    // Test: year increment from Dec 31 century leap year (divisible by 400)
    task automatic test_year_increment_dec31_400leap();
        // Set date to Dec 31, year 0x2000 (leap year divisible by 400)
        set_date(16'h2000, 8'h12, 8'h31);
        check_year(16'h2000, "year_increment_dec31_400leap initial");
        pulse_ppd();
        // Expected: 0x2001
        check_year(16'h2001, "year_increment_dec31_400leap after ppd");
    endtask

    // Test: multiple consecutive year increments
    task automatic test_multiple_year_increments();
        // Set date to Dec 31, year 0x2019
        set_date(16'h2019, 8'h12, 8'h31);
        check_year(16'h2019, "multiple_year_increments initial");
        // Pulse 3 times: 2020, 2021, 2022
        pulse_ppd();
        check_year(16'h2020, "multiple_year_increments after 1st ppd");
        pulse_ppd();
        check_year(16'h2021, "multiple_year_increments after 2nd ppd");
        pulse_ppd();
        check_year(16'h2022, "multiple_year_increments after 3rd ppd");
    endtask

    // Test: year increment with BCD carry chain across all digits
    task automatic test_bcd_carry_chain();
        // Set date to Dec 31, year 0x1999
        set_date(16'h1999, 8'h12, 8'h31);
        check_year(16'h1999, "bcd_carry_chain initial");
        pulse_ppd();
        // Expected: 0x2000
        check_year(16'h2000, "bcd_carry_chain after ppd");
    endtask

    // Test: no year increment on non-last-day-of-year
    task automatic test_no_year_increment_midyear();
        // Set date to June 15, year 0x2023
        set_date(16'h2023, 8'h06, 8'h15);
        check_year(16'h2023, "no_year_increment_midyear initial");
        pulse_ppd();
        // Expected: year still 0x2023
        check_year(16'h2023, "no_year_increment_midyear after ppd");
    endtask

    // Test: no year increment on Dec 30
    task automatic test_no_year_increment_dec30();
        // Set date to Dec 30, year 0x2023
        set_date(16'h2023, 8'h12, 8'h30);
        check_year(16'h2023, "no_year_increment_dec30 initial");
        pulse_ppd();
        // Expected: year still 0x2023
        check_year(16'h2023, "no_year_increment_dec30 after ppd");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_ppd = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;

        // Wait for reset/initialization (DUT has no explicit reset, but let clocks run)
        repeat(5) @(negedge i_clk);

        // Run all tests
        test_year_ones_increment();
        test_year_tens_increment();
        test_year_hundreds_increment();
        test_year_thousands_increment();
        test_no_year_increment_feb28();
        test_no_year_increment_feb29();
        test_year_increment_dec31_leap();
        test_year_increment_dec31_century();
        test_year_increment_dec31_400leap();
        test_multiple_year_increments();
        test_bcd_carry_chain();
        test_no_year_increment_midyear();
        test_no_year_increment_dec30();

        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

endmodule
