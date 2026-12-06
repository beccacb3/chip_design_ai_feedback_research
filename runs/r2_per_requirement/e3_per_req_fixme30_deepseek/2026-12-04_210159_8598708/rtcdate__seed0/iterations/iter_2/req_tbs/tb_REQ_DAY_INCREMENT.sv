`timescale 1ns/1ps

module tb_REQ_DAY_INCREMENT;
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
    
    // Task: Perform Wishbone write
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
    
    // Task: Perform Wishbone read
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
    
    // Task: Check date via read
    task check_date(input [3:0] exp_day_ones, input [1:0] exp_day_tens,
                    input [3:0] exp_mon, input [11:0] exp_year);
        reg [31:0] read_data;
        reg [3:0] day_ones;
        reg [1:0] day_tens;
        reg [3:0] mon;
        reg [11:0] year;
        begin
            wb_read(read_data);
            day_ones = read_data[3:0];
            day_tens = read_data[5:4];
            mon = read_data[11:8];
            year = read_data[31:20];
            
            if (day_ones !== exp_day_ones || day_tens !== exp_day_tens) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Day mismatch: expected %0d%0d, got %0d%0d",
                       exp_day_tens, exp_day_ones, day_tens, day_ones);
            end
            if (mon !== exp_mon) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Month mismatch: expected %0d, got %0d",
                       exp_mon, mon);
            end
            if (year !== exp_year) begin
                $fatal(1, "FAIL: [REQ_DAY_INCREMENT] Year mismatch: expected %0d, got %0d",
                       exp_year, year);
            end
        end
    endtask
    
    // Helper function to encode date for Wishbone write
    // day is BCD encoded: bits[3:0] = ones, bits[5:4] = tens
    function [31:0] encode_date(input [5:0] day_bcd, input [3:0] mon, input [11:0] year);
        begin
            encode_date = {year, 8'h00, mon, day_bcd};
        end
    endfunction
    
    // Test scenarios
    initial begin
        reg [31:0] write_data;
        
        // Wait for initialization
        @(negedge i_clk);
        
        // ========== Test 1: normal_day_increment ==========
        // Set date to 01/01/2020 (day=01 BCD)
        write_data = encode_date(6'h01, 4'h1, 12'h000);
        wb_write(write_data);
        check_date(4'h1, 2'b00, 4'h1, 12'h000);
        
        // Increment day
        apply_ppd();
        check_date(4'h2, 2'b00, 4'h1, 12'h000);
        
        // Increment again
        apply_ppd();
        check_date(4'h3, 2'b00, 4'h1, 12'h000);
        
        // ========== Test 2: day_tens_increment ==========
        // Set date to 08/01/2020 (day=08 BCD)
        write_data = encode_date(6'h08, 4'h1, 12'h000);
        wb_write(write_data);
        check_date(4'h8, 2'b00, 4'h1, 12'h000);
        
        // Increment to 09
        apply_ppd();
        check_date(4'h9, 2'b00, 4'h1, 12'h000);
        
        // Increment to 10 (tens digit should increment)
        apply_ppd();
        check_date(4'h0, 2'b01, 4'h1, 12'h000);
        
        // Increment to 11
        apply_ppd();
        check_date(4'h1, 2'b01, 4'h1, 12'h000);
        
        // ========== Test 3: last_day_reset ==========
        // Test January 31st (31 days in month) - BCD day=31
        write_data = encode_date(6'h31, 4'h1, 12'h000);
        wb_write(write_data);
        check_date(4'h1, 2'b11, 4'h1, 12'h000);
        
        // Increment should reset to 01/02
        apply_ppd();
        check_date(4'h1, 2'b00, 4'h2, 12'h000);
        
        // Test April 30th (30 days in month) - BCD day=30
        write_data = encode_date(6'h30, 4'h4, 12'h000);
        wb_write(write_data);
        check_date(4'h0, 2'b11, 4'h4, 12'h000);
        
        // Increment should reset to 01/05
        apply_ppd();
        check_date(4'h1, 2'b00, 4'h5, 12'h000);
        
        // Test February 28th in non-leap year (2021) - BCD day=28
        write_data = encode_date(6'h28, 4'h2, 12'h001);
        wb_write(write_data);
        check_date(4'h8, 2'b10, 4'h2, 12'h001);
        
        // Increment should reset to 01/03
        apply_ppd();
        check_date(4'h1, 2'b00, 4'h3, 12'h001);
        
        // Test February 29th in leap year (2020) - BCD day=29
        write_data = encode_date(6'h29, 4'h2, 12'h000);
        wb_write(write_data);
        check_date(4'h9, 2'b10, 4'h2, 12'h000);
        
        // Increment should reset to 01/03
        apply_ppd();
        check_date(4'h1, 2'b00, 4'h3, 12'h000);
        
        // Test December 31st (end of year) - BCD day=31
        write_data = encode_date(6'h31, 4'hC, 12'h000);
        wb_write(write_data);
        check_date(4'h1, 2'b11, 4'hC, 12'h000);
        
        // Increment should reset to 01/01/2021
        apply_ppd();
        check_date(4'h1, 2'b00, 4'h1, 12'h001);
        
        // All tests passed
        $display("PASS: [REQ_DAY_INCREMENT]");
        $finish;
    end

endmodule
