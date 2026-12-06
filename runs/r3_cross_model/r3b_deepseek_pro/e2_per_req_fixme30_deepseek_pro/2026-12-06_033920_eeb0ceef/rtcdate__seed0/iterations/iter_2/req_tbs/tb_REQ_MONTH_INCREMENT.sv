`timescale 1ns/1ps

module tb_REQ_MONTH_INCREMENT;

    // DUT signals
    reg         i_clk;
    reg         i_ppd;
    reg         i_wb_cyc;
    reg         i_wb_stb;
    reg         i_wb_we;
    reg  [31:0] i_wb_data;
    wire        o_wb_ack;
    wire        o_wb_stall;
    wire [31:0] o_wb_data;

    // DUT instantiation
    rtcdate dut (
        .i_clk      (i_clk),
        .i_ppd      (i_ppd),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Extract BCD fields from o_wb_data
    // o_wb_data format: {year[15:0], month[7:0], day[7:0]}
    function [7:0] get_month;
        input [31:0] data;
        begin
            get_month = data[15:8];
        end
    endfunction

    function [7:0] get_day;
        input [31:0] data;
        begin
            get_day = data[7:0];
        end
    endfunction

    function [15:0] get_year;
        input [31:0] data;
        begin
            get_year = data[31:16];
        end
    endfunction

    // Read current date via Wishbone (o_wb_data is always available)
    function [31:0] read_date;
        begin
            read_date = o_wb_data;
        end
    endfunction

    // Check month value matches expected BCD
    task check_month;
        input [7:0] expected_month;
        input [8*20:1] context;
        reg [7:0] actual_month;
        begin
            actual_month = get_month(read_date());
            if (actual_month !== expected_month) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %0s: Expected month = 8'h%02h, got 8'h%02h",
                       context, expected_month, actual_month);
            end
        end
    endtask

    // Check day value matches expected BCD
    task check_day;
        input [7:0] expected_day;
        input [8*20:1] context;
        reg [7:0] actual_day;
        begin
            actual_day = get_day(read_date());
            if (actual_day !== expected_day) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %0s: Expected day = 8'h%02h, got 8'h%02h",
                       context, expected_day, actual_day);
            end
        end
    endtask

    // Check year value matches expected BCD
    task check_year;
        input [15:0] expected_year;
        input [8*20:1] context;
        reg [15:0] actual_year;
        begin
            actual_year = get_year(read_date());
            if (actual_year !== expected_year) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] %0s: Expected year = 16'h%04h, got 16'h%04h",
                       context, expected_year, actual_year);
            end
        end
    endtask

    // Wishbone write task
    task wb_write;
        input [31:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Wait for ack
            while (!o_wb_ack) @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Pulse i_ppd for one clock cycle
    task pulse_ppd;
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Initialize DUT to a known state via Wishbone writes
    task init_date;
        input [7:0]  day;
        input [7:0]  month;
        input [15:0] year;
        reg [31:0] wdata;
        begin
            // Assemble data word: {year, month, day}
            wdata = {year, month, day};
            wb_write(wdata);
            // Verify write took effect
            check_day(day, "init_date day");
            check_month(month, "init_date month");
            check_year(year, "init_date year");
        end
    endtask

    // ============================================================
    // Test procedures
    // ============================================================
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for power-up stabilization
        repeat(5) @(negedge i_clk);

        $display("=== Starting REQ_MONTH_INCREMENT tests ===");

        // --------------------------------------------------------
        // Test 1: month_increment - basic month rollover
        // Set date to Jan 31, 2023 (non-leap year)
        // After i_ppd, month should become Feb (02), day=01
        // --------------------------------------------------------
        $display("Test 1: month_increment (Jan 31 -> Feb 01)");
        init_date(8'h31, 8'h01, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "month_increment day");
        check_month(8'h02, "month_increment month");
        check_year(16'h2023, "month_increment year");

        // --------------------------------------------------------
        // Test 2: month_tens_increment - month ones digit wraps from 9 to 0,
        //         tens digit increments (Sep 30 -> Oct 01)
        // Set date to Sep 30, 2023 (month=09, day=30)
        // After i_ppd, month should become 10 (BCD 0x10)
        // --------------------------------------------------------
        $display("Test 2: month_tens_increment (Sep 30 -> Oct 01)");
        init_date(8'h30, 8'h09, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "month_tens_increment day");
        check_month(8'h10, "month_tens_increment month");
        check_year(16'h2023, "month_tens_increment year");

        // --------------------------------------------------------
        // Test 3: year_end_reset - December 31 rolls to January 01,
        //         year increments
        // Set date to Dec 31, 2023
        // After i_ppd, month=01, day=01, year=2024
        // --------------------------------------------------------
        $display("Test 3: year_end_reset (Dec 31 -> Jan 01, year++)");
        init_date(8'h31, 8'h12, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "year_end_reset day");
        check_month(8'h01, "year_end_reset month");
        check_year(16'h2024, "year_end_reset year");

        // --------------------------------------------------------
        // Test 4: month 11 -> 12 (Nov 30 -> Dec 01)
        // --------------------------------------------------------
        $display("Test 4: month 11 -> 12 (Nov 30 -> Dec 01)");
        init_date(8'h30, 8'h11, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "month 11->12 day");
        check_month(8'h12, "month 11->12 month");
        check_year(16'h2023, "month 11->12 year");

        // --------------------------------------------------------
        // Test 5: month 08 -> 09 (ones digit 8->9, no wrap)
        // --------------------------------------------------------
        $display("Test 5: month 08 -> 09 (Aug 31 -> Sep 01)");
        init_date(8'h31, 8'h08, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "month 08->09 day");
        check_month(8'h09, "month 08->09 month");
        check_year(16'h2023, "month 08->09 year");

        // --------------------------------------------------------
        // Test 6: Leap year February 29 -> Mar 01
        // --------------------------------------------------------
        $display("Test 6: Leap year Feb 29 -> Mar 01");
        init_date(8'h29, 8'h02, 16'h2024);
        pulse_ppd();
        check_day(8'h01, "leap Feb 29->Mar 01 day");
        check_month(8'h03, "leap Feb 29->Mar 01 month");
        check_year(16'h2024, "leap Feb 29->Mar 01 year");

        // --------------------------------------------------------
        // Test 7: Non-leap year February 28 -> Mar 01
        // --------------------------------------------------------
        $display("Test 7: Non-leap year Feb 28 -> Mar 01");
        init_date(8'h28, 8'h02, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "non-leap Feb 28->Mar 01 day");
        check_month(8'h03, "non-leap Feb 28->Mar 01 month");
        check_year(16'h2023, "non-leap Feb 28->Mar 01 year");

        // --------------------------------------------------------
        // Test 8: Month with 30 days - Apr 30 -> May 01
        // --------------------------------------------------------
        $display("Test 8: Apr 30 -> May 01");
        init_date(8'h30, 8'h04, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "Apr 30->May 01 day");
        check_month(8'h05, "Apr 30->May 01 month");
        check_year(16'h2023, "Apr 30->May 01 year");

        // --------------------------------------------------------
        // Test 9: Month with 31 days - Mar 31 -> Apr 01
        // --------------------------------------------------------
        $display("Test 9: Mar 31 -> Apr 01");
        init_date(8'h31, 8'h03, 16'h2023);
        pulse_ppd();
        check_day(8'h01, "Mar 31->Apr 01 day");
        check_month(8'h04, "Mar 31->Apr 01 month");
        check_year(16'h2023, "Mar 31->Apr 01 year");

        // --------------------------------------------------------
        // Test 10: BCD wrap for month 19 -> 20 (if DUT allows invalid month)
        // DUT may correct invalid entries; we verify graceful handling
        // --------------------------------------------------------
        $display("Test 10: Attempt month 19 -> 20 (DUT may correct)");
        init_date(8'h31, 8'h19, 16'h2023);
        $display("Month after write 19: %h", get_month(read_date()));
        pulse_ppd();
        $display("Month after ppd: %h", get_month(read_date()));

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

endmodule
