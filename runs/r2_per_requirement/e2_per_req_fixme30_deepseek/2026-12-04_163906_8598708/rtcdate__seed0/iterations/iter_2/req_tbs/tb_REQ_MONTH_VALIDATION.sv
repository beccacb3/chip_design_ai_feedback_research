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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Simulation timeout");
    end

endmodule
