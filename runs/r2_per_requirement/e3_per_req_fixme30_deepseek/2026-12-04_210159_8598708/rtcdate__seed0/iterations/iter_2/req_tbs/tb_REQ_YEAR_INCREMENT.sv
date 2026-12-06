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
    
    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;
    
    // Task: Write date via Wishbone
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Write not acknowledged");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Read date via Wishbone
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Read not acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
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
    
    // Task: Check year value
    task check_year(input [15:0] expected, input string scenario);
        reg [31:0] read_data;
        reg [15:0] actual_year;
        begin
            wb_read(read_data);
            actual_year = read_data[31:16];
            if (actual_year !== expected) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] %s - Expected year %04h, got %04h", 
                       scenario, expected, actual_year);
            end
        end
    endtask
    
    // Task: Setup date to Dec 31 of given year
    task setup_date(input [15:0] year);
        reg [31:0] write_data;
        begin
            // Format: year[31:16], month[15:8], day[7:0]
            write_data = {year, 8'h12, 8'h31};
            wb_write(write_data);
            // Verify write was successful
            check_year(year, $sformatf("setup year %04h", year));
        end
    endtask
    
    // Test scenarios
    initial begin
        reg [31:0] read_data;
        reg [15:0] test_year;
        reg [15:0] max_year;
        
        // Wait for initialization
        #20;
        
        // Determine maximum year supported by DUT
        // Try writing 9999 and reading back
        wb_write({16'h9999, 8'h12, 8'h31});
        wb_read(read_data);
        max_year = read_data[31:16];
        
        if (max_year == 16'h9999) begin
            // DUT supports 4-digit year
            // Test 1: year_ones_increment (2009 -> 2010)
            test_year = 16'h2009;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h2010, "year_ones_increment");
            
            // Test 2: year_tens_increment (2019 -> 2020)
            test_year = 16'h2019;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h2020, "year_tens_increment");
            
            // Test 3: year_hundreds_increment (2099 -> 2100)
            test_year = 16'h2099;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h2100, "year_hundreds_increment");
            
            // Test 4: year_thousands_increment (9999 -> 0000)
            test_year = 16'h9999;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0000, "year_thousands_increment");
            
            // Test 5: Multiple increments (2019 -> 2021)
            test_year = 16'h2019;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h2020, "multiple_increments first");
            apply_ppd();
            check_year(16'h2021, "multiple_increments second");
            
            // Test 6: Non-December 31 should not increment year
            // Setup Jan 1, 2020
            wb_write({16'h2020, 8'h01, 8'h01});
            check_year(16'h2020, "setup non_dec31");
            apply_ppd();
            check_year(16'h2020, "non_dec31 no increment");
        end
        else if (max_year == 16'h0999) begin
            // DUT supports 3-digit year (max 999)
            // Test 1: year_ones_increment (209 -> 210)
            test_year = 16'h0209;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0210, "year_ones_increment");
            
            // Test 2: year_tens_increment (219 -> 220)
            test_year = 16'h0219;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0220, "year_tens_increment");
            
            // Test 3: year_hundreds_increment (299 -> 300)
            test_year = 16'h0299;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0300, "year_hundreds_increment");
            
            // Test 4: year_thousands_increment (999 -> 000)
            test_year = 16'h0999;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0000, "year_thousands_increment");
            
            // Test 5: Multiple increments (219 -> 221)
            test_year = 16'h0219;
            setup_date(test_year);
            apply_ppd();
            check_year(16'h0220, "multiple_increments first");
            apply_ppd();
            check_year(16'h0221, "multiple_increments second");
            
            // Test 6: Non-December 31 should not increment year
            // Setup Jan 1, 2020
            wb_write({16'h0200, 8'h01, 8'h01});
            check_year(16'h0200, "setup non_dec31");
            apply_ppd();
            check_year(16'h0200, "non_dec31 no increment");
        end
        else begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Unsupported year width - got %04h", max_year);
        end
        
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Simulation timeout");
    end

endmodule
