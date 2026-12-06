`timescale 1ns / 1ps

module tb_rtcdate;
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

    // Testbench expected state
    reg [4:0]   exp_day;
    reg [3:0]   exp_mon;
    reg [14:0]  exp_year;

    // Clock generation
    always #5 i_clk = ~i_clk;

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

    // Helper functions
    function automatic integer is_leap_year(input [14:0] year);
        if ((year % 400) == 0)
            return 1;
        else if ((year % 100) == 0)
            return 0;
        else if ((year % 4) == 0)
            return 1;
        else
            return 0;
    endfunction

    function automatic integer days_in_month(input [3:0] month, input [14:0] year);
        case (month)
            4'd1:  return 31;
            4'd2:  return is_leap_year(year) ? 29 : 28;
            4'd3:  return 31;
            4'd4:  return 30;
            4'd5:  return 31;
            4'd6:  return 30;
            4'd7:  return 31;
            4'd8:  return 31;
            4'd9:  return 30;
            4'd10: return 31;
            4'd11: return 30;
            4'd12: return 31;
            default: return 31;
        endcase
    endfunction

    // Advance expected date by one day
    task automatic advance_expected_date;
        integer max_day;
        max_day = days_in_month(exp_mon, exp_year);
        if (exp_day == max_day) begin
            exp_day = 1;
            if (exp_mon == 12) begin
                exp_mon = 1;
                exp_year = exp_year + 1;
            end else begin
                exp_mon = exp_mon + 1;
            end
        end else begin
            exp_day = exp_day + 1;
        end
    endtask

    // Wishbone write task
    // Drives signals on negedge, waits for ack, then waits one full
    // posedge for DUT registers to update before returning.
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        // Wait for the posedge where DUT registers update
        @(posedge i_clk);
        // Small delay to ensure any combinational settling
        #1;
    endtask

    // Wishbone read task
    // Returns after ack is received. Caller should sample o_wb_data
    // after this task returns.
    task automatic wb_read;
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        @(negedge i_clk);
    endtask

    // Read current DUT date and sync expected state
    task automatic sync_expected_from_dut;
        reg [31:0] dut_val;
        wb_read;
        dut_val = o_wb_data;
        exp_day  = dut_val[4:0];
        exp_mon  = dut_val[11:8];
        exp_year = dut_val[26:12];
    endtask

    // Check DUT outputs against expected values
    task automatic check_date;
        reg [31:0] dut_val;
        wb_read;
        dut_val = o_wb_data;
        if (dut_val[4:0]   !== exp_day)  $fatal(1, "FAIL: Day mismatch. Expected %0d, got %0d", exp_day, dut_val[4:0]);
        if (dut_val[11:8]  !== exp_mon)  $fatal(1, "FAIL: Month mismatch. Expected %0d, got %0d", exp_mon, dut_val[11:8]);
        if (dut_val[26:12] !== exp_year) $fatal(1, "FAIL: Year mismatch. Expected %0d, got %0d", exp_year, dut_val[26:12]);
    endtask

    // Pulse i_ppd for one cycle and advance expected date
    task automatic pulse_ppd;
        @(negedge i_clk);
        i_ppd = 1;
        @(negedge i_clk);
        i_ppd = 0;
        advance_expected_date;
    endtask

    // Advance to a target date by pulsing i_ppd
    task automatic advance_to_date(input [4:0] target_day, input [3:0] target_mon, input [14:0] target_year);
        while (!(exp_day == target_day && exp_mon == target_mon && exp_year == target_year))
            pulse_ppd;
    endtask

    // Initialization
    initial begin
        i_clk     = 0;
        i_ppd     = 0;
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        i_wb_data = 32'h0;

        // Wait for stabilization with i_ppd held low
        repeat(10) @(negedge i_clk);

        // Check o_wb_stall is always 0
        if (o_wb_stall !== 1'b0)
            $fatal(1, "FAIL: o_wb_stall should be 0, got %b", o_wb_stall);

        // ============================================
        // Initialize DUT to a known-valid state: year=2000, month=1, day=1
        // Use a date far from boundary conditions to avoid correction ambiguity.
        // ============================================
        wb_write({15'd2000, 4'd1, 5'd1});
        // Sync expected state from actual DUT readback
        sync_expected_from_dut;
        // Verify the write took effect (day=1, mon=1, year=2000)
        if (exp_day !== 5'd1 || exp_mon !== 4'd1 || exp_year !== 15'd2000)
            $fatal(1, "FAIL: Initial write did not set date to 1/1/2000. Got %0d/%0d/%0d", exp_day, exp_mon, exp_year);

        // ============================================
        // Test 1: Basic day increment
        // ============================================
        pulse_ppd; // 2/1/2000
        check_date;

        // ============================================
        // Test 2: Month boundary (January -> February)
        // ============================================
        advance_to_date(31, 1, 2000);
        check_date;
        // Next day should be Feb 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 3: February leap year (year 2000 is leap)
        // ============================================
        advance_to_date(28, 2, 2000);
        check_date;
        // Next day should be Feb 29
        pulse_ppd;
        check_date;
        // Next day should be Mar 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 4: Year boundary (Dec 31 -> Jan 1)
        // ============================================
        advance_to_date(31, 12, 2000);
        check_date;
        // Next day should be Jan 1, year 2001
        pulse_ppd;
        check_date;

        // ============================================
        // Test 5: Non-leap year (year 2001) - Feb 28
        // ============================================
        advance_to_date(28, 2, 2001);
        check_date;
        // Next day should be Mar 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 6: Century year (year 2100) - not leap
        // ============================================
        wb_write({15'd2100, 4'd2, 5'd28});
        exp_day  = 28;
        exp_mon  = 2;
        exp_year = 2100;
        check_date;
        // Next day should be Mar 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 7: 400-year leap (year 2400) - leap
        // ============================================
        wb_write({15'd2400, 4'd2, 5'd28});
        exp_day  = 28;
        exp_mon  = 2;
        exp_year = 2400;
        check_date;
        // Next day should be Feb 29
        pulse_ppd;
        check_date;
        // Next day should be Mar 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 8: Wishbone write - set specific date
        // ============================================
        wb_write({15'd2023, 4'd6, 5'd15});
        exp_day  = 15;
        exp_mon  = 6;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 9: Increment after write
        // ============================================
        pulse_ppd; // 16/6/2023
        check_date;

        // ============================================
        // Test 10: Write invalid day (day=0) - correction
        // ============================================
        wb_write({15'd2023, 4'd6, 5'd0});
        // Specification says invalid entries are corrected.
        // RTL forces day to 1 if 0.
        exp_day  = 1;
        exp_mon  = 6;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 11: Write invalid month (month=13) - correction
        // ============================================
        wb_write({15'd2023, 4'd13, 5'd10});
        // RTL forces month to 1 if > 12
        exp_day  = 10;
        exp_mon  = 1;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 12: Write invalid day for month (Feb 30) - correction
        // ============================================
        wb_write({15'd2023, 4'd2, 5'd30});
        // RTL forces day to last day of month (28 for 2023)
        exp_day  = 28;
        exp_mon  = 2;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 13: Write leap year Feb 29
        // ============================================
        wb_write({15'd2024, 4'd2, 5'd29});
        exp_day  = 29;
        exp_mon  = 2;
        exp_year = 2024;
        check_date;
        // Increment to Mar 1
        pulse_ppd;
        check_date;

        // ============================================
        // Test 14: Write non-leap year Feb 29 - correction
        // ============================================
        wb_write({15'd2023, 4'd2, 5'd29});
        // Should be corrected to Feb 28
        exp_day  = 28;
        exp_mon  = 2;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 15: Multiple consecutive i_ppd pulses
        // ============================================
        wb_write({15'd2023, 4'd12, 5'd30});
        exp_day  = 30;
        exp_mon  = 12;
        exp_year = 2023;
        pulse_ppd; // Dec 31
        pulse_ppd; // Jan 1 2024
        check_date;

        // ============================================
        // Test 16: Wishbone ack behavior
        // ============================================
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we  = 0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b1)
            $fatal(1, "FAIL: o_wb_ack not asserted during valid cycle");
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b0)
            $fatal(1, "FAIL: o_wb_ack not deasserted after cycle");

        // ============================================
        // Test 17: Year rollover at 32767 (max 15-bit)
        // ============================================
        wb_write({15'd32767, 4'd12, 5'd31});
        exp_day  = 31;
        exp_mon  = 12;
        exp_year = 32767;
        pulse_ppd; // Should roll to year 0
        check_date;

        // ============================================
        // Test 18: Month with 30 days (April)
        // ============================================
        wb_write({15'd2023, 4'd4, 5'd30});
        exp_day  = 30;
        exp_mon  = 4;
        exp_year = 2023;
        pulse_ppd; // May 1
        check_date;

        // ============================================
        // Test 19: Month with 31 days (May)
        // ============================================
        wb_write({15'd2023, 4'd5, 5'd31});
        exp_day  = 31;
        exp_mon  = 5;
        exp_year = 2023;
        pulse_ppd; // June 1
        check_date;

        // ============================================
        // Test 20: Write month=0 correction
        // ============================================
        wb_write({15'd2023, 4'd0, 5'd10});
        // RTL forces month to 1 if 0
        exp_day  = 10;
        exp_mon  = 1;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 21: Write day exceeding month max (e.g., Apr 31)
        // ============================================
        wb_write({15'd2023, 4'd4, 5'd31});
        // RTL forces day to last day of month (30 for April)
        exp_day  = 30;
        exp_mon  = 4;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 22: Write day=31 to February non-leap
        // ============================================
        wb_write({15'd2023, 4'd2, 5'd31});
        // RTL forces day to 28
        exp_day  = 28;
        exp_mon  = 2;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 23: Write day=31 to February leap year
        // ============================================
        wb_write({15'd2024, 4'd2, 5'd31});
        // RTL forces day to 29
        exp_day  = 29;
        exp_mon  = 2;
        exp_year = 2024;
        check_date;

        // ============================================
        // Test 24: Write day=32 (exceeds any month)
        // ============================================
        wb_write({15'd2023, 4'd1, 5'd32});
        // RTL forces day to 31 (max for January)
        exp_day  = 31;
        exp_mon  = 1;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 25: Write month=15 (exceeds max)
        // ============================================
        wb_write({15'd2023, 4'd15, 5'd5});
        // RTL forces month to 1
        exp_day  = 5;
        exp_mon  = 1;
        exp_year = 2023;
        check_date;

        // ============================================
        // Test 26: Back-to-back writes without read
        // ============================================
        wb_write({15'd2025, 4'd3, 5'd10});
        exp_day  = 10;
        exp_mon  = 3;
        exp_year = 2025;
        wb_write({15'd2026, 4'd7, 5'd20});
        exp_day  = 20;
        exp_mon  = 7;
        exp_year = 2026;
        check_date;

        // ============================================
        // Test 27: i_ppd ignored during Wishbone cycle
        // ============================================
        wb_write({15'd2023, 4'd1, 5'd1});
        exp_day  = 1;
        exp_mon  = 1;
        exp_year = 2023;
        // Start a write but also pulse i_ppd in same cycle
        @(negedge i_clk);
        i_wb_cyc  = 1;
        i_wb_stb  = 1;
        i_wb_we   = 1;
        i_wb_data = {15'd2023, 4'd1, 5'd10};
        i_ppd     = 1;
        @(negedge i_clk);
        i_ppd     = 0;
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  = 0;
        i_wb_stb  = 0;
        i_wb_we   = 0;
        @(posedge i_clk);
        #1;
        // The write should take precedence; date should be 10/1/2023
        exp_day  = 10;
        exp_mon  = 1;
        exp_year = 2023;
        check_date;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
