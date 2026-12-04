`timescale 1ns/1ps

// ===== Requirement Group: REQ_DAY_INCREMENT =====
module tb_REQ_DAY_INCREMENT;
    reg __req_done = 1'b0;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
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
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone
    task write_date(input [7:0] day, input [7:0] mon, input [15:0] year);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, mon, day};
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Read date and check
    task check_date(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string test_name);
        reg [31:0] read_data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            if (read_data[7:0] !== exp_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Day mismatch. Expected %02h, got %02h", test_name, exp_day, read_data[7:0]); end
            end
            if (read_data[15:8] !== exp_mon) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Month mismatch. Expected %02h, got %02h", test_name, exp_mon, read_data[15:8]); end
            end
            if (read_data[31:16] !== exp_year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Year mismatch. Expected %04h, got %04h", test_name, exp_year, read_data[31:16]); end
            end
        end
    endtask
    
    // Task: Apply one PPD pulse
    task apply_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for reset
        #20;
        
        // Test 1: normal_day_increment (day 01 -> 02)
        write_date(8'h01, 8'h01, 16'h2024);
        check_date(8'h01, 8'h01, 16'h2024, "initial_setup");
        apply_ppd();
        check_date(8'h02, 8'h01, 16'h2024, "normal_day_increment");
        
        // Test 2: day_tens_increment (day 09 -> 10)
        write_date(8'h09, 8'h01, 16'h2024);
        check_date(8'h09, 8'h01, 16'h2024, "setup_day_09");
        apply_ppd();
        check_date(8'h10, 8'h01, 16'h2024, "day_tens_increment");
        
        // Test 3: day_tens_increment again (day 19 -> 20)
        write_date(8'h19, 8'h01, 16'h2024);
        check_date(8'h19, 8'h01, 16'h2024, "setup_day_19");
        apply_ppd();
        check_date(8'h20, 8'h01, 16'h2024, "day_tens_increment_2");
        
        // Test 4: last_day_reset (Jan 31 -> Feb 01)
        write_date(8'h31, 8'h01, 16'h2024);
        check_date(8'h31, 8'h01, 16'h2024, "setup_jan_31");
        apply_ppd();
        check_date(8'h01, 8'h02, 16'h2024, "last_day_reset_jan");
        
        // Test 5: last_day_reset for 30-day month (Apr 30 -> May 01)
        write_date(8'h30, 8'h04, 16'h2024);
        check_date(8'h30, 8'h04, 16'h2024, "setup_apr_30");
        apply_ppd();
        check_date(8'h01, 8'h05, 16'h2024, "last_day_reset_apr");
        
        // Test 6: last_day_reset for February non-leap (Feb 28 -> Mar 01)
        write_date(8'h28, 8'h02, 16'h2023);
        check_date(8'h28, 8'h02, 16'h2023, "setup_feb_28_nonleap");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2023, "last_day_reset_feb_nonleap");
        
        // Test 7: last_day_reset for February leap (Feb 29 -> Mar 01)
        write_date(8'h29, 8'h02, 16'h2024);
        check_date(8'h29, 8'h02, 16'h2024, "setup_feb_29_leap");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "last_day_reset_feb_leap");
        
        // Test 8: last_day_reset for December (Dec 31 -> Jan 01 next year)
        write_date(8'h31, 8'h12, 16'h2024);
        check_date(8'h31, 8'h12, 16'h2024, "setup_dec_31");
        apply_ppd();
        check_date(8'h01, 8'h01, 16'h2025, "last_day_reset_dec");
        
        // Test 9: day_tens_increment with wrap (29 -> 30)
        write_date(8'h29, 8'h01, 16'h2024);
        check_date(8'h29, 8'h01, 16'h2024, "setup_day_29");
        apply_ppd();
        check_date(8'h30, 8'h01, 16'h2024, "day_tens_increment_3");
        
        // Test 10: consecutive increments
        write_date(8'h28, 8'h02, 16'h2024);
        check_date(8'h28, 8'h02, 16'h2024, "setup_feb_28_leap");
        apply_ppd();
        check_date(8'h29, 8'h02, 16'h2024, "consecutive_inc_1");
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "consecutive_inc_2");
        
        $display("PASS: [REQ_DAY_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_MONTH_VALIDATION =====
module tb_REQ_MONTH_VALIDATION;
    reg __req_done = 1'b0;
    // DUT signals
    logic i_clk;
    logic i_ppd;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [31:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [31:0] o_wb_data;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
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
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to read current date
    task wb_read(output [31:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check month value
    task check_month(input [7:0] expected, input string scenario);
        logic [31:0] read_data;
        begin
            wb_read(read_data);
            if (read_data[15:8] !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       scenario, expected, read_data[15:8]); end
            end
        end
    endtask
    
    // Task to write month value and check reset
    task test_month_value(input [7:0] month_val, input string scenario);
        logic [31:0] write_data;
        begin
            // Write with current day=1, year=2000
            write_data = 32'h07D00100; // year=2000, month=month_val, day=1
            write_data[15:8] = month_val;
            wb_write(write_data);
            #1;
            // Check that month is reset to 1
            check_month(8'h01, scenario);
            test_count = test_count + 1;
        end
    endtask
    
    // Task to write valid month and verify it's preserved
    task test_valid_month(input [7:0] month_val, input string scenario);
        logic [31:0] write_data;
        begin
            write_data = 32'h07D00100; // year=2000, month=month_val, day=1
            write_data[15:8] = month_val;
            wb_write(write_data);
            #1;
            check_month(month_val, scenario);
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Wait for reset/initialization
        #20;
        
        // Test 1: month_zero - Write month=0, should reset to 1
        test_month_value(8'h00, "month_zero");
        
        // Test 2: month_overflow - Write month=13, should reset to 1
        test_month_value(8'h0D, "month_overflow");
        
        // Test 3: month_bcd_invalid - Write month=0x1A (BCD ones digit = 10), should reset to 1
        test_month_value(8'h1A, "month_bcd_invalid");
        
        // Test 4: month_bcd_invalid - Write month=0x2F (BCD ones digit = 15), should reset to 1
        test_month_value(8'h2F, "month_bcd_invalid");
        
        // Test 5: Valid month=5 should not be reset
        test_valid_month(8'h05, "valid_month_5");
        
        // Test 6: month=0x0C (12) has BCD ones digit=12 > 9, should reset to 1
        test_month_value(8'h0C, "month_12_bcd_invalid");
        
        // Test 7: month=0x10 (BCD ones digit = 0, valid) should not be reset
        test_valid_month(8'h10, "valid_month_bcd_10");
        
        // Test 8: month=0x19 (25 decimal, > 12) should reset to 1
        test_month_value(8'h19, "month_overflow_19");
        
        // Test 9: month=0x1B (BCD ones digit = 11, invalid) should reset
        test_month_value(8'h1B, "month_bcd_invalid_1B");
        
        // Test 10: month=0x20 (32 decimal, > 12) should reset to 1
        test_month_value(8'h20, "month_overflow_20");
        
        // Test 11: month=0x2A (BCD ones digit = 10, invalid) should reset
        test_month_value(8'h2A, "month_bcd_invalid_2A");
        
        // Test 12: month=0xFF (255 decimal, > 12) should reset to 1
        test_month_value(8'hFF, "month_overflow_FF");
        
        // Test 13: Verify month reset happens on every clock cycle
        begin
            logic [31:0] write_data;
            logic [31:0] read_data;
            // Write invalid month
            write_data = 32'h07D00001; // year=2000, month=0, day=1
            wb_write(write_data);
            #1;
            // Check immediately
            wb_read(read_data);
            if (read_data[15:8] !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_immediate: Expected month 1, got %0d", read_data[15:8]); end
            end
            // Wait a few cycles and check again
            repeat(3) @(posedge i_clk);
            #1;
            wb_read(read_data);
            if (read_data[15:8] !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_after_cycles: Expected month 1, got %0d", read_data[15:8]); end
            end
            test_count = test_count + 1;
        end
        
        // Test 14: Verify month reset works with ppd pulse
        begin
            logic [31:0] write_data;
            logic [31:0] read_data;
            // Write invalid month
            write_data = 32'h07D00001; // year=2000, month=0, day=1
            wb_write(write_data);
            #1;
            // Apply ppd pulse
            @(posedge i_clk);
            #1;
            i_ppd = 1;
            @(posedge i_clk);
            #1;
            i_ppd = 0;
            #1;
            // Check month is still 1
            wb_read(read_data);
            if (read_data[15:8] !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_with_ppd: Expected month 1, got %0d", read_data[15:8]); end
            end
            test_count = test_count + 1;
        end
        
        // Test 15: Verify valid month=11 (0x11) is preserved
        test_valid_month(8'h11, "valid_month_11");
        
        // Test 16: Verify month=1 (0x01) is preserved
        test_valid_month(8'h01, "valid_month_1");
        
        // Test 17: Verify month=9 (0x09) is preserved
        test_valid_month(8'h09, "valid_month_9");
        
        // Test 18: Verify month=12 (0x12) is preserved (BCD valid, <= 12)
        test_valid_month(8'h12, "valid_month_12");
        
        // Test 19: Verify month=0x0A (10 decimal, BCD ones digit=10) should reset
        test_month_value(8'h0A, "month_bcd_invalid_0A");
        
        // Test 20: Verify month=0x0B (11 decimal, BCD ones digit=11) should reset
        test_month_value(8'h0B, "month_bcd_invalid_0B");
        
        // All tests passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_DAY_INCREMENT u_REQ_DAY_INCREMENT();
    tb_REQ_MONTH_VALIDATION u_REQ_MONTH_VALIDATION();

    initial begin
        wait (u_REQ_DAY_INCREMENT.__req_done && u_REQ_MONTH_VALIDATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
