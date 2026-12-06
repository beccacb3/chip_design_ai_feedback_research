`timescale 1ns/1ps

module tb_REQ_MONTH_VALIDATION;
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
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       test_name, expected_month, read_data[15:8]);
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
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       test_name, expected_month, read_data[15:8]);
            end
        end
    endtask
    
    initial begin
        // Initialize
        @(negedge i_clk);
        
        // Test 1: month_zero - Write month = 0, should reset to 1
        check_month_after_write(32'h0000_0000, 8'h01, "month_zero");
        
        // Test 2: month_overflow - Write month = 13, should reset to 1
        check_month_after_write(32'h0000_0D01, 8'h01, "month_overflow_13");
        
        // Test 3: month_overflow - Write month = 255, should reset to 1
        check_month_after_write(32'h0000_FF01, 8'h01, "month_overflow_255");
        
        // Test 4: month_bcd_invalid - Write month = 10 (BCD ones digit = 0, valid)
        check_month_after_write(32'h0000_0A01, 8'h0A, "month_bcd_valid_10");
        
        // Test 5: month_bcd_invalid - Write month = 11 (BCD ones digit = 1, valid)
        check_month_after_write(32'h0000_0B01, 8'h0B, "month_bcd_valid_11");
        
        // Test 6: month_bcd_invalid - Write month = 12 (BCD ones digit = 2, valid)
        check_month_after_write(32'h0000_0C01, 8'h0C, "month_bcd_valid_12");
        
        // Test 7: month_bcd_invalid - Write month = 0x1A (BCD ones digit = 10, invalid)
        check_month_after_write(32'h0000_1A01, 8'h01, "month_bcd_invalid_1A");
        
        // Test 8: month_bcd_invalid - Write month = 0x1F (BCD ones digit = 15, invalid)
        check_month_after_write(32'h0000_1F01, 8'h01, "month_bcd_invalid_1F");
        
        // Test 9: month_bcd_invalid - Write month = 0x20 (BCD ones digit = 0, but tens digit = 2, month > 12)
        check_month_after_write(32'h0000_2001, 8'h01, "month_overflow_20");
        
        // Test 10: Verify month stays valid over multiple clock cycles
        check_month_after_cycles(32'h0000_0001, 10, 8'h01, "month_zero_stable");
        
        // Test 11: Verify valid month 12 stays valid
        check_month_after_cycles(32'h0000_0C01, 5, 8'h0C, "month_12_stable");
        
        // Test 12: Verify valid month 1 stays valid
        check_month_after_cycles(32'h0000_0101, 5, 8'h01, "month_1_stable");
        
        // Test 13: Verify month 0x0A (10) stays valid
        check_month_after_cycles(32'h0000_0A01, 5, 8'h0A, "month_10_stable");
        
        // Test 14: Verify month 0x0B (11) stays valid
        check_month_after_cycles(32'h0000_0B01, 5, 8'h0B, "month_11_stable");
        
        // Test 15: Verify month 0x1A (26) resets to 1 and stays
        check_month_after_cycles(32'h0000_1A01, 5, 8'h01, "month_1A_stable");
        
        // Test 16: Verify month 0x0D (13) resets to 1 and stays
        check_month_after_cycles(32'h0000_0D01, 5, 8'h01, "month_13_stable");
        
        // Test 17: Verify month 0x00 resets to 1 and stays
        check_month_after_cycles(32'h0000_0001, 5, 8'h01, "month_00_stable");
        
        // Test 18: Verify month 0x1F (31) resets to 1
        check_month_after_write(32'h0000_1F01, 8'h01, "month_bcd_invalid_1F");
        
        // Test 19: Verify month 0x2A (42) resets to 1
        check_month_after_write(32'h0000_2A01, 8'h01, "month_overflow_2A");
        
        // Test 20: Verify month 0x99 (153) resets to 1
        check_month_after_write(32'h0000_9901, 8'h01, "month_overflow_99");
        
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Simulation timeout");
    end

endmodule
