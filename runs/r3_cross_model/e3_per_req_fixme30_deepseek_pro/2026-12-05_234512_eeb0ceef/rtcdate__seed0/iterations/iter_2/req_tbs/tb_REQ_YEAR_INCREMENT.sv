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
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Pulse i_ppd for one clock cycle
    task automatic pulse_ppd;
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
    // Note: r_year[13:12] is the thousands digit (2-bit field, max value 3)
    //       r_year[11:8]  is the hundreds digit
    //       r_year[7:4]   is the tens digit
    //       r_year[3:0]   is the ones digit
    task automatic check_year(input logic [15:0] expected, input string reason);
        logic [31:0] read_data;
        wb_read(read_data);
        if (read_data[31:16] !== expected) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Expected year=0x%04h, got 0x%04h",
                   reason, expected, read_data[31:16]);
        end
    endtask

    // Set initial date via Wishbone
    task automatic set_date(input logic [15:0] year, input logic [7:0] month, input logic [7:0] day);
        logic [31:0] wdata;
        wdata = {year, month, day};
        wb_write(wdata);
    endtask

    // Test: year_ones_increment
    // Year 2008 -> 2009 on Dec 31
    task automatic test_year_ones_increment;
        set_date(16'h2008, 8'h12, 8'h31);
        check_year(16'h2008, "year_ones_increment initial");
        pulse_ppd;
        check_year(16'h2009, "year_ones_increment after ppd");
    endtask

    // Test: year_tens_increment
    // Year 2099 -> 2100 on Dec 31 (tens wraps 9->0, hundreds increments)
    task automatic test_year_tens_increment;
        set_date(16'h2099, 8'h12, 8'h31);
        check_year(16'h2099, "year_tens_increment initial");
        pulse_ppd;
        check_year(16'h2100, "year_tens_increment after ppd");
    endtask

    // Test: year_hundreds_increment
    // Year 2999 -> 3000 on Dec 31 (hundreds wraps 9->0, thousands increments)
    // Thousands digit is 2-bit, so 2->3 is valid
    task automatic test_year_hundreds_increment;
        set_date(16'h2999, 8'h12, 8'h31);
        check_year(16'h2999, "year_hundreds_increment initial");
        pulse_ppd;
        check_year(16'h3000, "year_hundreds_increment after ppd");
    endtask

    // Test: year_thousands_increment
    // Year 3999 -> 0000 on Dec 31 (thousands wraps 3->0, all digits wrap)
    // Thousands digit is 2-bit (max 3), so 3999 is the maximum valid year
    task automatic test_year_thousands_increment;
        set_date(16'h3999, 8'h12, 8'h31);
        check_year(16'h3999, "year_thousands_increment initial");
        pulse_ppd;
        check_year(16'h0000, "year_thousands_increment after ppd");
    endtask

    // Test: year increment from non-leap year Feb 28 to Mar 1 (no year change)
    task automatic test_no_year_increment_feb28;
        set_date(16'h2023, 8'h02, 8'h28);
        check_year(16'h2023, "no_year_increment_feb28 initial");
        pulse_ppd;
        check_year(16'h2023, "no_year_increment_feb28 after ppd");
    endtask

    // Test: year increment from leap year Feb 29 to Mar 1 (no year change)
    task automatic test_no_year_increment_feb29;
        set_date(16'h2024, 8'h02, 8'h29);
        check_year(16'h2024, "no_year_increment_feb29 initial");
        pulse_ppd;
        check_year(16'h2024, "no_year_increment_feb29 after ppd");
    endtask

    // Test: year increment from Dec 31 non-century leap year
    task automatic test_year_increment_dec31_leap;
        set_date(16'h2024, 8'h12, 8'h31);
        check_year(16'h2024, "year_increment_dec31_leap initial");
        pulse_ppd;
        check_year(16'h2025, "year_increment_dec31_leap after ppd");
    endtask

    // Test: year increment from Dec 31 century non-leap year
    task automatic test_year_increment_dec31_century;
        set_date(16'h2100, 8'h12, 8'h31);
        check_year(16'h2100, "year_increment_dec31_century initial");
        pulse_ppd;
        check_year(16'h2101, "year_increment_dec31_century after ppd");
    endtask

    // Test: year increment from Dec 31 century leap year (divisible by 400)
    task automatic test_year_increment_dec31_400leap;
        set_date(16'h2000, 8'h12, 8'h31);
        check_year(16'h2000, "year_increment_dec31_400leap initial");
        pulse_ppd;
        check_year(16'h2001, "year_increment_dec31_400leap after ppd");
    endtask

    // Test: multiple consecutive year increments
    task automatic test_multiple_year_increments;
        set_date(16'h2019, 8'h12, 8'h31);
        check_year(16'h2019, "multiple_year_increments initial");
        pulse_ppd;
        check_year(16'h2020, "multiple_year_increments after 1st ppd");
        pulse_ppd;
        check_year(16'h2021, "multiple_year_increments after 2nd ppd");
        pulse_ppd;
        check_year(16'h2022, "multiple_year_increments after 3rd ppd");
    endtask

    // Test: year increment with BCD carry chain across all digits
    // 1999 -> 2000 (ones wraps, tens wraps, hundreds wraps, thousands increments)
    task automatic test_bcd_carry_chain;
        set_date(16'h1999, 8'h12, 8'h31);
        check_year(16'h1999, "bcd_carry_chain initial");
        pulse_ppd;
        check_year(16'h2000, "bcd_carry_chain after ppd");
    endtask

    // Test: no year increment on non-last-day-of-year
    task automatic test_no_year_increment_midyear;
        set_date(16'h2023, 8'h06, 8'h15);
        check_year(16'h2023, "no_year_increment_midyear initial");
        pulse_ppd;
        check_year(16'h2023, "no_year_increment_midyear after ppd");
    endtask

    // Test: no year increment on Dec 30
    task automatic test_no_year_increment_dec30;
        set_date(16'h2023, 8'h12, 8'h30);
        check_year(16'h2023, "no_year_increment_dec30 initial");
        pulse_ppd;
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

        // Wait for initialization (let clocks run)
        repeat(5) @(negedge i_clk);

        // Run all tests
        test_year_ones_increment;
        test_year_tens_increment;
        test_year_hundreds_increment;
        test_year_thousands_increment;
        test_no_year_increment_feb28;
        test_no_year_increment_feb29;
        test_year_increment_dec31_leap;
        test_year_increment_dec31_century;
        test_year_increment_dec31_400leap;
        test_multiple_year_increments;
        test_bcd_carry_chain;
        test_no_year_increment_midyear;
        test_no_year_increment_dec30;

        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

endmodule
