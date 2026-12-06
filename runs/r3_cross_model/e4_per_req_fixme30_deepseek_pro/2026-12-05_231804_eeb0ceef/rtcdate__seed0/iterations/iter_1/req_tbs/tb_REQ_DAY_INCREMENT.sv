module tb_REQ_DAY_INCREMENT;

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

    // Expected date tracking
    reg [5:0] exp_day;   // BCD: [5:4] tens, [3:0] ones
    reg [3:0] exp_mon;
    reg [7:0] exp_year;

    // Helper function: convert BCD day to integer
    function automatic int bcd_to_int(input [5:0] bcd);
        return (bcd[5:4] * 10) + bcd[3:0];
    endfunction

    // Helper function: convert integer to BCD day
    function automatic [5:0] int_to_bcd_day(input int val);
        int tens;
        int ones;
        tens = val / 10;
        ones = val % 10;
        int_to_bcd_day = { tens[1:0], ones[3:0] };
    endfunction

    // Helper function: check if year is leap year
    function automatic int is_leap_year(input [7:0] year);
        int y;
        y = year;
        if (y % 400 == 0) return 1;
        if (y % 100 == 0) return 0;
        if (y % 4 == 0)   return 1;
        return 0;
    endfunction

    // Helper function: days in month
    function automatic int days_in_month(input [3:0] mon, input [7:0] year);
        case (mon)
            1,3,5,7,8,10,12: return 31;
            4,6,9,11:        return 30;
            2:               return is_leap_year(year) ? 29 : 28;
            default:         return 31;
        endcase
    endfunction

    // Task: Wishbone write to set date registers
    task automatic wb_write(input [7:0] year, input [3:0] mon, input [5:0] day);
        i_wb_data = {16'h0000, year[7:0], mon[3:0], day[5:0]};
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        @(posedge i_clk);
    endtask

    // Task: generate a single i_ppd pulse
    task automatic pulse_ppd;
        @(negedge i_clk);
        i_ppd = 1;
        @(negedge i_clk);
        i_ppd = 0;
        @(posedge i_clk);  // let DUT process
    endtask

    // Task: check current date via Wishbone read
    task automatic check_date(input [7:0] exp_y, input [3:0] exp_m, input [5:0] exp_d);
        reg [31:0] rd_data;
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 0;
        @(posedge i_clk);
        while (!o_wb_ack) @(posedge i_clk);
        rd_data = o_wb_data;
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        @(posedge i_clk);

        if (rd_data[5:0] !== exp_d)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Day mismatch: expected %h, got %h", exp_d, rd_data[5:0]);
        if (rd_data[9:6] !== exp_m)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Month mismatch: expected %h, got %h", exp_m, rd_data[9:6]);
        if (rd_data[23:16] !== exp_y)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Year mismatch: expected %h, got %h", exp_y, rd_data[23:16]);
    endtask

    // Task: update expected date after one day increment
    task automatic advance_expected_date;
        int last_day;
        last_day = days_in_month(exp_mon, exp_year);
        if (bcd_to_int(exp_day) == last_day) begin
            exp_day = int_to_bcd_day(1);
            if (exp_mon == 12) begin
                exp_mon  = 1;
                exp_year = exp_year + 1;
            end else begin
                exp_mon = exp_mon + 1;
            end
        end else begin
            exp_day = int_to_bcd_day(bcd_to_int(exp_day) + 1);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        i_clk    = 0;
        i_ppd    = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we  = 0;
        i_wb_data = 32'h0;

        // Wait for reset-like stabilization
        repeat(5) @(posedge i_clk);

        // --------------------------------------------------------
        // TEST 1: normal_day_increment
        // Set date to 2024-01-05 (non-boundary day)
        // --------------------------------------------------------
        exp_year = 8'd24;
        exp_mon  = 4'd1;
        exp_day  = int_to_bcd_day(5);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);

        // Apply 3 pulses, check each step
        repeat (3) begin
            pulse_ppd();
            advance_expected_date();
            check_date(exp_year, exp_mon, exp_day);
        end

        // --------------------------------------------------------
        // TEST 2: day_tens_increment
        // Set date to 2024-01-09 (ones digit = 9, tens = 0)
        // --------------------------------------------------------
        exp_year = 8'd24;
        exp_mon  = 4'd1;
        exp_day  = int_to_bcd_day(9);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);

        // One pulse: 09 -> 10 (tens digit increments, ones wraps to 0)
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h10)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment failed: expected 10, got %h", exp_day);

        // Continue from 10 to 11
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);

        // Test 19 -> 20
        exp_day = int_to_bcd_day(19);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h20)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment from 19 failed: expected 20, got %h", exp_day);

        // Test 29 -> 30
        exp_day = int_to_bcd_day(29);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h30)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Tens increment from 29 failed: expected 30, got %h", exp_day);

        // --------------------------------------------------------
        // TEST 3: last_day_reset
        // Test month boundary (non-December)
        // --------------------------------------------------------
        // January 31 -> February 1
        exp_year = 8'd24;
        exp_mon  = 4'd1;
        exp_day  = int_to_bcd_day(31);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd2)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Month boundary Jan->Feb failed");

        // February 28 -> February 29 (leap year 2024)
        exp_day = int_to_bcd_day(28);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h29 || exp_mon !== 4'd2)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 28->29 leap year failed");

        // February 29 -> March 1 (leap year)
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd3)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 29->Mar 1 leap year failed");

        // Test non-leap year: 2023-02-28 -> 2023-03-01
        exp_year = 8'd23;
        exp_mon  = 4'd2;
        exp_day  = int_to_bcd_day(28);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd3)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Feb 28->Mar 1 non-leap year failed");

        // Test year boundary: 2023-12-31 -> 2024-01-01
        exp_year = 8'd23;
        exp_mon  = 4'd12;
        exp_day  = int_to_bcd_day(31);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd1 || exp_year !== 8'd24)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Year boundary Dec 31->Jan 1 failed");

        // Test 30-day month: April 30 -> May 1
        exp_year = 8'd24;
        exp_mon  = 4'd4;
        exp_day  = int_to_bcd_day(30);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd5)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] 30-day month boundary failed");

        // Test 31-day month: July 31 -> August 1
        exp_year = 8'd24;
        exp_mon  = 4'd7;
        exp_day  = int_to_bcd_day(31);
        wb_write(exp_year, exp_mon, exp_day);
        check_date(exp_year, exp_mon, exp_day);
        pulse_ppd();
        advance_expected_date();
        check_date(exp_year, exp_mon, exp_day);
        if (exp_day !== 6'h01 || exp_mon !== 4'd8)
            $fatal(1, "FAIL: [REQ_DAY_INCREMENT] 31-day month boundary Jul->Aug failed");

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
