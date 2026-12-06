`timescale 1ns/1ps

// ===== Requirement Group: REQ_DAY_INCREMENT =====
module tb_REQ_DAY_INCREMENT;
    reg __req_done = 1'b0;
    // DUT interface signals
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
    
    // Clock generation - 10ns period
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone
    task write_date(input [7:0] day, input [7:0] month, input [15:0] year);
        begin
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, month, day};
            @(negedge i_clk);
            #1;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_cyc = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Read date via Wishbone
    task read_date(output [31:0] data);
        begin
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            data = o_wb_data;
            @(negedge i_clk);
            #1;
            i_wb_stb = 0;
            i_wb_cyc = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Apply one day pulse - synchronized with clock
    task apply_ppd();
        begin
            @(negedge i_clk);
            #1;
            i_ppd = 1;
            // Hold through the next posedge to ensure DUT samples it
            @(posedge i_clk);
            #1;
            i_ppd = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Check current date
    task check_date(input [7:0] exp_day, input [7:0] exp_mon, input [15:0] exp_year, input string scenario);
        reg [31:0] read_data;
        reg [7:0] day;
        reg [7:0] mon;
        reg [15:0] year;
        begin
            read_date(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            year = read_data[31:16];
            
            if (day !== exp_day) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Day mismatch. Expected %02d, got %02d", scenario, exp_day, day); end
            end
            if (mon !== exp_mon) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Month mismatch. Expected %02d, got %02d", scenario, exp_mon, mon); end
            end
            if (year !== exp_year) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_INCREMENT] %s: Year mismatch. Expected %04d, got %04d", scenario, exp_year, year); end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for initialization
        #20;
        
        // Scenario: normal_day_increment
        // Set date to 2024-01-15 (mid-month)
        write_date(8'h15, 8'h01, 16'h2024);
        check_date(8'h15, 8'h01, 16'h2024, "normal_day_increment setup");
        
        // Apply one day pulse
        apply_ppd();
        check_date(8'h16, 8'h01, 16'h2024, "normal_day_increment");
        
        // Apply another day pulse
        apply_ppd();
        check_date(8'h17, 8'h01, 16'h2024, "normal_day_increment second");
        
        // Scenario: day_tens_increment
        // Set date to 2024-01-09 (ones digit 9)
        write_date(8'h09, 8'h01, 16'h2024);
        check_date(8'h09, 8'h01, 16'h2024, "day_tens_increment setup");
        
        // Apply one day pulse - should go to 10
        apply_ppd();
        check_date(8'h10, 8'h01, 16'h2024, "day_tens_increment");
        
        // Set date to 2024-01-19 (ones digit 9, tens digit 1)
        write_date(8'h19, 8'h01, 16'h2024);
        check_date(8'h19, 8'h01, 16'h2024, "day_tens_increment setup2");
        
        // Apply one day pulse - should go to 20
        apply_ppd();
        check_date(8'h20, 8'h01, 16'h2024, "day_tens_increment second");
        
        // Scenario: last_day_reset
        // Test January 31st (31-day month)
        write_date(8'h31, 8'h01, 16'h2024);
        check_date(8'h31, 8'h01, 16'h2024, "last_day_reset setup Jan");
        
        // Apply one day pulse - should go to Feb 1
        apply_ppd();
        check_date(8'h01, 8'h02, 16'h2024, "last_day_reset Jan->Feb");
        
        // Test February 28th in non-leap year (2023)
        write_date(8'h28, 8'h02, 16'h2023);
        check_date(8'h28, 8'h02, 16'h2023, "last_day_reset setup Feb non-leap");
        
        // Apply one day pulse - should go to Mar 1
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2023, "last_day_reset Feb->Mar non-leap");
        
        // Test February 29th in leap year (2024)
        write_date(8'h29, 8'h02, 16'h2024);
        check_date(8'h29, 8'h02, 16'h2024, "last_day_reset setup Feb leap");
        
        // Apply one day pulse - should go to Mar 1
        apply_ppd();
        check_date(8'h01, 8'h03, 16'h2024, "last_day_reset Feb->Mar leap");
        
        // Test April 30th (30-day month)
        write_date(8'h30, 8'h04, 16'h2024);
        check_date(8'h30, 8'h04, 16'h2024, "last_day_reset setup Apr");
        
        // Apply one day pulse - should go to May 1
        apply_ppd();
        check_date(8'h01, 8'h05, 16'h2024, "last_day_reset Apr->May");
        
        // Test December 31st (end of year)
        write_date(8'h31, 8'h12, 16'h2024);
        check_date(8'h31, 8'h12, 16'h2024, "last_day_reset setup Dec");
        
        // Apply one day pulse - should go to Jan 1, 2025
        apply_ppd();
        check_date(8'h01, 8'h01, 16'h2025, "last_day_reset Dec->Jan year rollover");
        
        // All tests passed
        $display("PASS: [REQ_DAY_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LEAP_YEAR_CALCULATION =====
module tb_REQ_LEAP_YEAR_CALCULATION;
    reg __req_done = 1'b0;
    // DUT signals
    logic i_clk;
    logic i_ppd;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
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
    
    // Testbench variables
    logic [31:0] read_data;
    int test_num = 0;
    
    // Clock generation
    initial begin
        i_clk = 0;
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;
        
        // Run tests
        run_leap_year_tests();
        
        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Clock toggle task
    task toggle_clk;
        begin
            #5 i_clk = 1;
            #5 i_clk = 0;
        end
    endtask
    
    // Wishbone write task
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            toggle_clk();
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            toggle_clk();
        end
    endtask
    
    // Wishbone read task
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            toggle_clk();
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            toggle_clk();
        end
    endtask
    
    // Check February rollover behavior for a given year
    task check_february_rollover(input [15:0] yr, input int is_leap);
        int expected_days;
        int day, mon;
        int i;
        logic [31:0] wb_data;
        
        begin
            expected_days = is_leap ? 29 : 28;
            
            // Set to Feb 1
            wb_data = {yr, 8'h02, 8'h01};
            wb_write(wb_data);
            
            // Verify write
            wb_read(read_data);
            if (read_data[31:16] !== yr || read_data[15:8] !== 8'h02 || read_data[7:0] !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write verification failed for year %0d, got %h", yr, read_data); end
            end
            
            // Increment through February
            for (i = 1; i < expected_days; i++) begin
                @(negedge i_clk);
                i_ppd = 1;
                toggle_clk();
                i_ppd = 0;
                toggle_clk();
            end
            
            // Read current date - should be Feb 28/29
            wb_read(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            
            if (mon !== 8'h02) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month changed incorrectly for year %0d, expected Feb, got %0d", yr, mon); end
            end
            
            if (day !== expected_days) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day mismatch for year %0d, expected %0d, got %0d", yr, expected_days, day); end
            end
            
            // One more increment should roll to March 1
            @(negedge i_clk);
            i_ppd = 1;
            toggle_clk();
            i_ppd = 0;
            toggle_clk();
            
            wb_read(read_data);
            day = read_data[7:0];
            mon = read_data[15:8];
            
            if (mon !== 8'h03 || day !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Date rollover failed for year %0d, expected Mar 1, got mon=%0d day=%0d", yr, mon, day); end
            end
        end
    endtask
    
    // Check leap year behavior for a given year
    task check_leap_year(input [31:0] year, input int expected_leap);
        logic [15:0] yr;
        
        begin
            yr = year[15:0];
            
            // Verify February rollover behavior
            check_february_rollover(yr, expected_leap);
            
            test_num++;
        end
    endtask
    
    // Main test sequence
    task run_leap_year_tests;
        begin
            // Test 1: Non-leap year (2023 - not divisible by 4)
            check_leap_year(32'h000007E7, 0); // 2023
            
            // Test 2: Leap year (2024 - divisible by 4, not century)
            check_leap_year(32'h000007E8, 1); // 2024
            
            // Test 3: Century non-leap year (1900 - divisible by 100, not 400)
            check_leap_year(32'h0000076C, 0); // 1900
            
            // Test 4: Century leap year (2000 - divisible by 400)
            check_leap_year(32'h000007D0, 1); // 2000
            
            // Test 5: Another non-leap year (2100 - century, not divisible by 400)
            check_leap_year(32'h00000834, 0); // 2100
            
            // Test 6: Another leap year (2004 - divisible by 4, not century)
            check_leap_year(32'h000007D4, 1); // 2004
            
            // Test 7: Year 0 (divisible by 400)
            check_leap_year(32'h00000000, 1); // 0
            
            // Test 8: Year 100 (century, not divisible by 400)
            check_leap_year(32'h00000064, 0); // 100
            
            // Test 9: Year 400 (divisible by 400)
            check_leap_year(32'h00000190, 1); // 400
            
            // Test 10: Year 1999 (non-leap)
            check_leap_year(32'h000007CF, 0); // 1999
        end
    endtask
    
endmodule

// ===== Requirement Group: REQ_DAY_VALIDATION =====
module tb_REQ_DAY_VALIDATION;
    reg __req_done = 1'b0;
  // DUT signals
  logic i_clk = 0;
  logic i_ppd = 0;
  logic i_wb_cyc = 0;
  logic i_wb_stb = 0;
  logic i_wb_we = 0;
  logic [31:0] i_wb_data = 32'h0;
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

  // Clock generation
  always #5 i_clk = ~i_clk;

  // Task: perform Wishbone write
  task wb_write(input [31:0] data);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1;
      i_wb_stb = 1;
      i_wb_we = 1;
      i_wb_data = data;
      @(posedge i_clk);
      @(negedge i_clk);
      i_wb_cyc = 0;
      i_wb_stb = 0;
      i_wb_we = 0;
      i_wb_data = 32'h0;
    end
  endtask

  // Task: perform Wishbone read
  task wb_read(output [31:0] data);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1;
      i_wb_stb = 1;
      i_wb_we = 0;
      @(posedge i_clk);
      @(negedge i_clk);
      data = o_wb_data;
      i_wb_cyc = 0;
      i_wb_stb = 0;
    end
  endtask

  // Task: check day value after invalid write
  task check_day_reset(input [31:0] invalid_data, input string scenario);
    logic [31:0] read_data;
    begin
      wb_write(invalid_data);
      // Wait one clock for validation to occur
      @(posedge i_clk);
      @(negedge i_clk);
      wb_read(read_data);
      if (read_data[7:0] !== 8'h01) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s: day not reset to 1, got %0d", scenario, read_data[7:0]); end
      end
    end
  endtask

  initial begin
    // Initialize with valid date: day=15, month=6, year=2024
    wb_write(32'h20240615);
    
    // Test 1: day_zero - write day=0
    check_day_reset(32'h20240600, "day_zero");
    
    // Test 2: day_overflow - write day=32
    check_day_reset(32'h20240632, "day_overflow");
    
    // Test 3: day_bcd_invalid - write day=10 (BCD ones digit = 0, valid)
    // Test day=20 (BCD ones digit = 0, valid)
    // Test day=30 (BCD ones digit = 0, valid)
    // Test day=11 (BCD ones digit = 1, valid)
    // Test day=19 (BCD ones digit = 9, valid)
    // Test day=1A (BCD ones digit = 10, invalid - but hex 0x1A = 26 decimal)
    // For BCD invalid, we need day where ones digit > 9 in BCD
    // Day 0x0A = 10 decimal, but BCD ones digit = 0xA = 10 > 9
    // However, day=10 decimal is valid. We need day with BCD ones digit > 9
    // Day 0x1A = 26 decimal, BCD ones digit = 0xA = 10 > 9
    check_day_reset(32'h2024061A, "day_bcd_invalid");
    
    // Also test day=0x0A (10 decimal, but BCD ones digit = 0xA = 10 > 9)
    check_day_reset(32'h2024060A, "day_bcd_invalid_2");
    
    $display("PASS: [REQ_DAY_VALIDATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_MONTH_VALIDATION =====
module tb_REQ_MONTH_VALIDATION;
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
    
    // Task to perform Wishbone write
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to read current date
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check month value after write
    task check_month_after_write(input [31:0] write_data, input [7:0] expected_month, input string test_name);
        reg [31:0] read_data;
        begin
            wb_write(write_data);
            wb_read(read_data);
            if (read_data[15:8] !== expected_month) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       test_name, expected_month, read_data[15:8]); end
            end
        end
    endtask
    
    // Task to check month after clock cycles without write
    task check_month_after_cycles(input [31:0] write_data, input int cycles, input [7:0] expected_month, input string test_name);
        reg [31:0] read_data;
        int i;
        begin
            wb_write(write_data);
            repeat (cycles) @(posedge i_clk);
            wb_read(read_data);
            if (read_data[15:8] !== expected_month) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       test_name, expected_month, read_data[15:8]); end
            end
        end
    endtask
    
    initial begin
        // Initialize
        @(negedge i_clk);
        
        // Test 1: month_zero - Write month = 0, should reset to 1
        check_month_after_write(32'h0000_0001, 8'h01, "month_zero");
        
        // Test 2: month_overflow - Write month = 13 (0x0D), should reset to 1
        check_month_after_write(32'h0000_0D01, 8'h01, "month_overflow_13");
        
        // Test 3: month_overflow - Write month = 255 (0xFF), should reset to 1
        check_month_after_write(32'h0000_FF01, 8'h01, "month_overflow_255");
        
        // Test 4: month_bcd_invalid - Write month = 0x0A (ones digit = 10, invalid), should reset to 1
        check_month_after_write(32'h0000_0A01, 8'h01, "month_bcd_invalid_0A");
        
        // Test 5: month_bcd_invalid - Write month = 0x0B (ones digit = 11, invalid), should reset to 1
        check_month_after_write(32'h0000_0B01, 8'h01, "month_bcd_invalid_0B");
        
        // Test 6: month_bcd_invalid - Write month = 0x0C (ones digit = 12, invalid), should reset to 1
        check_month_after_write(32'h0000_0C01, 8'h01, "month_bcd_invalid_0C");
        
        // Test 7: month_bcd_invalid - Write month = 0x1A (ones digit = 10, invalid), should reset to 1
        check_month_after_write(32'h0000_1A01, 8'h01, "month_bcd_invalid_1A");
        
        // Test 8: month_bcd_invalid - Write month = 0x1F (ones digit = 15, invalid), should reset to 1
        check_month_after_write(32'h0000_1F01, 8'h01, "month_bcd_invalid_1F");
        
        // Test 9: month_overflow - Write month = 0x20 (tens digit = 2, month > 12), should reset to 1
        check_month_after_write(32'h0000_2001, 8'h01, "month_overflow_20");
        
        // Test 10: Valid BCD month 10 (0x10) should stay valid
        check_month_after_write(32'h0000_1001, 8'h10, "month_bcd_valid_10");
        
        // Test 11: Valid BCD month 11 (0x11) should stay valid
        check_month_after_write(32'h0000_1101, 8'h11, "month_bcd_valid_11");
        
        // Test 12: Valid BCD month 12 (0x12) should stay valid
        check_month_after_write(32'h0000_1201, 8'h12, "month_bcd_valid_12");
        
        // Test 13: Verify month 0 stays reset to 1 over multiple clock cycles
        check_month_after_cycles(32'h0000_0001, 10, 8'h01, "month_zero_stable");
        
        // Test 14: Verify valid BCD month 12 (0x12) stays valid
        check_month_after_cycles(32'h0000_1201, 5, 8'h12, "month_12_stable");
        
        // Test 15: Verify valid BCD month 1 stays valid
        check_month_after_cycles(32'h0000_0101, 5, 8'h01, "month_1_stable");
        
        // Test 16: Verify valid BCD month 10 (0x10) stays valid
        check_month_after_cycles(32'h0000_1001, 5, 8'h10, "month_10_stable");
        
        // Test 17: Verify valid BCD month 11 (0x11) stays valid
        check_month_after_cycles(32'h0000_1101, 5, 8'h11, "month_11_stable");
        
        // Test 18: Verify month 0x1A (26) resets to 1 and stays
        check_month_after_cycles(32'h0000_1A01, 5, 8'h01, "month_1A_stable");
        
        // Test 19: Verify month 0x0D (13) resets to 1 and stays
        check_month_after_cycles(32'h0000_0D01, 5, 8'h01, "month_13_stable");
        
        // Test 20: Verify month 0x00 resets to 1 and stays
        check_month_after_cycles(32'h0000_0001, 5, 8'h01, "month_00_stable");
        
        // Test 21: Verify month 0x1F (31) resets to 1
        check_month_after_write(32'h0000_1F01, 8'h01, "month_bcd_invalid_1F_2");
        
        // Test 22: Verify month 0x2A (42) resets to 1
        check_month_after_write(32'h0000_2A01, 8'h01, "month_overflow_2A");
        
        // Test 23: Verify month 0x99 (153) resets to 1
        check_month_after_write(32'h0000_9901, 8'h01, "month_overflow_99");
        
        // Test 24: Verify month 0x0A resets to 1 and stays
        check_month_after_cycles(32'h0000_0A01, 5, 8'h01, "month_0A_stable");
        
        // Test 25: Verify month 0x0B resets to 1 and stays
        check_month_after_cycles(32'h0000_0B01, 5, 8'h01, "month_0B_stable");
        
        // Test 26: Verify month 0x0C resets to 1 and stays
        check_month_after_cycles(32'h0000_0C01, 5, 8'h01, "month_0C_stable");
        
        $display("PASS: [REQ_MONTH_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_YEAR_BCD_VALIDATION =====
module tb_REQ_YEAR_BCD_VALIDATION;
    reg __req_done = 1'b0;
    // DUT signals
    logic i_clk = 0;
    logic i_ppd = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [31:0] i_wb_data = 32'h0;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [31:0] o_wb_data;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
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
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            // Wait for acknowledgment
            wait(o_wb_ack);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h0;
            // Wait for ack to deassert
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            // Wait for acknowledgment
            wait(o_wb_ack);
            @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            // Wait for ack to deassert
            @(negedge i_clk);
        end
    endtask
    
    // Task to check year BCD validation
    task check_year_bcd(input [31:0] write_data, input string scenario);
        reg [31:0] read_data;
        reg [3:0] ones, tens, hundreds;
        reg [3:0] exp_ones, exp_tens, exp_hundreds;
        begin
            // Perform write
            wb_write(write_data);
            
            // Read back
            wb_read(read_data);
            
            // Extract BCD digits from read data (year is bits [31:16])
            ones = read_data[19:16];
            tens = read_data[23:20];
            hundreds = read_data[27:24];
            
            // Calculate expected values
            exp_ones = write_data[19:16] > 4'd9 ? 4'd0 : write_data[19:16];
            exp_tens = write_data[23:20] > 4'd9 ? 4'd0 : write_data[23:20];
            exp_hundreds = write_data[27:24] > 4'd9 ? 4'd0 : write_data[27:24];
            
            // Check each digit
            if (ones !== exp_ones) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: ones digit mismatch, expected %0d, got %0d", 
                       scenario, exp_ones, ones); end
            end
            if (tens !== exp_tens) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: tens digit mismatch, expected %0d, got %0d", 
                       scenario, exp_tens, tens); end
            end
            if (hundreds !== exp_hundreds) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] %s: hundreds digit mismatch, expected %0d, got %0d", 
                       scenario, exp_hundreds, hundreds); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Wait for initialization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: year_ones_invalid - ones digit = 10 (0xA)
        // Write year = 0x0A00 (ones=10, tens=0, hundreds=0)
        check_year_bcd(32'h00000A00, "year_ones_invalid");
        
        // Test 2: year_tens_invalid - tens digit = 12 (0xC)
        // Write year = 0x0C00 (ones=0, tens=12, hundreds=0)
        check_year_bcd(32'h0000C000, "year_tens_invalid");
        
        // Test 3: year_hundreds_invalid - hundreds digit = 15 (0xF)
        // Write year = 0x0F00 (ones=0, tens=0, hundreds=15)
        check_year_bcd(32'h0000F000, "year_hundreds_invalid");
        
        // Test 4: Multiple invalid digits simultaneously
        // Write year = 0x0AAA (ones=10, tens=10, hundreds=10)
        check_year_bcd(32'h0000AAAA, "multiple_invalid_digits");
        
        // Test 5: Valid BCD digits should remain unchanged
        // Write year = 0x1234 (ones=4, tens=3, hundreds=2)
        check_year_bcd(32'h00001234, "valid_bcd_digits");
        
        // Test 6: Boundary values - digit = 9 should be valid
        // Write year = 0x0999 (ones=9, tens=9, hundreds=9)
        check_year_bcd(32'h00000999, "boundary_valid_digits");
        
        // Test 7: All digits invalid
        // Write year = 0x0FFF (ones=15, tens=15, hundreds=15)
        check_year_bcd(32'h0000FFFF, "all_digits_invalid");
        
        // Test 8: Mixed valid/invalid
        // Write year = 0x0A1B (ones=11, tens=1, hundreds=10)
        check_year_bcd(32'h00000A1B, "mixed_valid_invalid");
        
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module rtcdate_combined_tb;
    tb_REQ_DAY_INCREMENT u_REQ_DAY_INCREMENT();
    tb_REQ_LEAP_YEAR_CALCULATION u_REQ_LEAP_YEAR_CALCULATION();
    tb_REQ_DAY_VALIDATION u_REQ_DAY_VALIDATION();
    tb_REQ_MONTH_VALIDATION u_REQ_MONTH_VALIDATION();
    tb_REQ_YEAR_BCD_VALIDATION u_REQ_YEAR_BCD_VALIDATION();

    initial begin
        wait (u_REQ_DAY_INCREMENT.__req_done && u_REQ_LEAP_YEAR_CALCULATION.__req_done && u_REQ_DAY_VALIDATION.__req_done && u_REQ_MONTH_VALIDATION.__req_done && u_REQ_YEAR_BCD_VALIDATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
