`timescale 1ns/1ps

module tb_REQ_YEAR_INCREMENT;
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
    
    // Task: Wishbone write with proper timing
    task wb_write(input [31:0] data);
        begin
            // Drive signals at negedge, hold for full clock cycle
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to sample on posedge
            @(posedge i_clk);
            // Wait for ack to be asserted
            @(posedge i_clk);
            
            // Deassert at negedge
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Small delay to ensure write completes
            @(negedge i_clk);
        end
    endtask
    
    // Task: Wishbone read with proper timing
    task wb_read(output [31:0] data);
        begin
            // Drive read request at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to sample and provide data
            @(posedge i_clk);
            @(posedge i_clk);
            
            // Capture data at negedge
            @(negedge i_clk);
            data = o_wb_data;
            
            // Deassert
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // Small delay
            @(negedge i_clk);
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
            @(negedge i_clk);
        end
    endtask
    
    // Task: Set date via Wishbone
    // Format: {year[15:0], 8'h00, 4'h0, mon[3:0], day[3:0]}
    task set_date(input [3:0] day, input [3:0] mon, input [15:0] year);
        reg [31:0] wb_data;
        begin
            wb_data = {year[15:0], 8'h00, 4'h0, mon[3:0], day[3:0]};
            wb_write(wb_data);
        end
    endtask
    
    // Task: Read and check date
    task check_date(input [3:0] exp_day, input [3:0] exp_mon, input [15:0] exp_year, input string test_name);
        reg [31:0] read_data;
        reg [3:0] day;
        reg [3:0] mon;
        reg [15:0] year;
        begin
            wb_read(read_data);
            day = read_data[3:0];
            mon = read_data[11:8];
            year = read_data[31:16];
            
            if (day !== exp_day) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s: Day mismatch. Expected %0d, got %0d", test_name, exp_day, day);
            end
            if (mon !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s: Month mismatch. Expected %0d, got %0d", test_name, exp_mon, mon);
            end
            if (year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s: Year mismatch. Expected %04h, got %04h", test_name, exp_year, year);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for initial stabilization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: year_ones_increment (1999 -> 2000)
        set_date(4'h1, 4'h1, 16'h1999);
        check_date(4'h1, 4'h1, 16'h1999, "year_ones_increment setup");
        
        // Set to Dec 31, 1999
        set_date(4'hF, 4'hC, 16'h1999);
        check_date(4'hF, 4'hC, 16'h1999, "year_ones_increment setup Dec31");
        
        // Apply PPD - should increment to Jan 1, 2000
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h2000, "year_ones_increment");
        
        // Test 2: year_tens_increment (2099 -> 2100)
        set_date(4'hF, 4'hC, 16'h2099);
        check_date(4'hF, 4'hC, 16'h2099, "year_tens_increment setup");
        
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h2100, "year_tens_increment");
        
        // Test 3: year_hundreds_increment (9999 -> 0000)
        set_date(4'hF, 4'hC, 16'h9999);
        check_date(4'hF, 4'hC, 16'h9999, "year_hundreds_increment setup");
        
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h0000, "year_hundreds_increment");
        
        // Test 4: year_thousands_increment (0999 -> 1000)
        set_date(4'hF, 4'hC, 16'h0999);
        check_date(4'hF, 4'hC, 16'h0999, "year_thousands_increment setup");
        
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h1000, "year_thousands_increment");
        
        // Test 5: Multiple increments
        set_date(4'hF, 4'hC, 16'h1999);
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h2000, "multiple increment 1");
        apply_ppd();
        check_date(4'h2, 4'h1, 16'h2000, "multiple increment 2");
        
        // Test 6: Non-leap year Feb 28 -> Mar 1
        set_date(4'h8, 4'h2, 16'h2001);
        check_date(4'h8, 4'h2, 16'h2001, "feb non-leap setup");
        apply_ppd();
        check_date(4'h9, 4'h2, 16'h2001, "feb non-leap day 9");
        
        // Test 7: Leap year Feb 28 -> Feb 29
        set_date(4'h8, 4'h2, 16'h2000);
        check_date(4'h8, 4'h2, 16'h2000, "feb leap setup");
        apply_ppd();
        check_date(4'h9, 4'h2, 16'h2000, "feb leap day 9");
        
        // Test 8: Century non-leap year 1900
        set_date(4'h8, 4'h2, 16'h1900);
        check_date(4'h8, 4'h2, 16'h1900, "century non-leap setup");
        apply_ppd();
        check_date(4'h9, 4'h2, 16'h1900, "century non-leap day 9");
        
        // Test 9: Century leap year 2000
        set_date(4'h8, 4'h2, 16'h2000);
        check_date(4'h8, 4'h2, 16'h2000, "century leap setup");
        apply_ppd();
        check_date(4'h9, 4'h2, 16'h2000, "century leap day 9");
        
        // Test 10: Month end - April 30 -> May 1
        set_date(4'hA, 4'h4, 16'h2001);
        check_date(4'hA, 4'h4, 16'h2001, "april 30 setup");
        apply_ppd();
        check_date(4'h1, 4'h5, 16'h2001, "april 30 -> may 1");
        
        // Test 11: December 31 -> January 1 (year increment)
        set_date(4'hF, 4'hC, 16'h2001);
        check_date(4'hF, 4'hC, 16'h2001, "dec 31 setup");
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h2002, "dec 31 -> jan 1");
        
        // Test 12: Year 9999 wrap
        set_date(4'hF, 4'hC, 16'h9999);
        check_date(4'hF, 4'hC, 16'h9999, "9999 setup");
        apply_ppd();
        check_date(4'h1, 4'h1, 16'h0000, "9999 wrap");
        
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Simulation timeout");
    end

endmodule
