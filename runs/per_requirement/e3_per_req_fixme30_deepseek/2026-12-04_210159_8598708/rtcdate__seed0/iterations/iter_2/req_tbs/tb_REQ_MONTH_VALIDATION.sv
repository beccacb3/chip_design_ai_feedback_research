`timescale 1ns/1ps

module tb_REQ_MONTH_VALIDATION;
    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [31:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // Testbench control
    integer test_num = 0;
    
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Task: Initialize Wishbone signals
    task init_wb();
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h00000000;
        i_ppd = 0;
    endtask
    
    // Task: Perform Wishbone write with proper acknowledgment
    task wb_write(input [31:0] data);
        begin
            // Wait for falling edge to set up signals
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for acknowledgment from DUT
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Wait for ack to be asserted
            while (!o_wb_ack) @(negedge i_clk);
            
            // Deassert signals after ack is seen
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h00000000;
            
            // Allow validation logic to settle
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h00000000;
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Wait for ack to be asserted
            while (!o_wb_ack) @(negedge i_clk);
            
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task: Check month value after write
    task check_month_after_write(input [31:0] write_data, input [7:0] expected_month, input string scenario);
        reg [31:0] read_data;
        begin
            wb_write(write_data);
            wb_read(read_data);
            if (read_data[15:8] !== expected_month) begin
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month 0x%0h, got 0x%0h", scenario, expected_month, read_data[15:8]);
            end
        end
    endtask
    
    // Task: Check month after clock cycles without write
    task check_month_after_cycles(input [31:0] write_data, input integer num_cycles, input [7:0] expected_month, input string scenario);
        reg [31:0] read_data;
        integer i;
        begin
            wb_write(write_data);
            // Run clock cycles without any stimulus
            for (i = 0; i < num_cycles; i++) begin
                @(posedge i_clk);
                @(negedge i_clk);
            end
            wb_read(read_data);
            if (read_data[15:8] !== expected_month) begin
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month 0x%0h, got 0x%0h", scenario, expected_month, read_data[15:8]);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        reg [31:0] read_data;
        
        // Initialize
        init_wb();
        @(posedge i_clk);
        @(negedge i_clk);
        
        // Test 1: month_zero - Write month = 0
        test_num = test_num + 1;
        $display("Test %0d: month_zero", test_num);
        check_month_after_write(32'h00000000, 8'h01, "month_zero");
        
        // Test 2: month_overflow - Write month = 13
        test_num = test_num + 1;
        $display("Test %0d: month_overflow (13)", test_num);
        check_month_after_write(32'h00000D00, 8'h01, "month_overflow_13");
        
        // Test 3: month_overflow - Write month = 255
        test_num = test_num + 1;
        $display("Test %0d: month_overflow (255)", test_num);
        check_month_after_write(32'h0000FF00, 8'h01, "month_overflow_255");
        
        // Test 4: month_bcd_invalid - Write month = 0x0A (BCD ones digit > 9)
        test_num = test_num + 1;
        $display("Test %0d: month_bcd_invalid (0x0A)", test_num);
        check_month_after_write(32'h00000A00, 8'h01, "month_bcd_invalid_0A");
        
        // Test 5: month_bcd_invalid - Write month = 0x1F (BCD ones digit > 9)
        test_num = test_num + 1;
        $display("Test %0d: month_bcd_invalid (0x1F)", test_num);
        check_month_after_write(32'h00001F00, 8'h01, "month_bcd_invalid_1F");
        
        // Test 6: Valid month should not be reset
        test_num = test_num + 1;
        $display("Test %0d: valid month 5", test_num);
        check_month_after_write(32'h00000500, 8'h05, "valid_month_5");
        
        // Test 7: Valid month 12 should not be reset
        test_num = test_num + 1;
        $display("Test %0d: valid month 12", test_num);
        check_month_after_write(32'h00000C00, 8'h0C, "valid_month_12");
        
        // Test 8: month_zero with clock cycles (validation on every cycle)
        test_num = test_num + 1;
        $display("Test %0d: month_zero with cycles", test_num);
        check_month_after_cycles(32'h00000000, 5, 8'h01, "month_zero_cycles");
        
        // Test 9: month_overflow with clock cycles
        test_num = test_num + 1;
        $display("Test %0d: month_overflow with cycles", test_num);
        check_month_after_cycles(32'h0000D000, 5, 8'h01, "month_overflow_cycles");
        
        // Test 10: month_bcd_invalid with clock cycles
        test_num = test_num + 1;
        $display("Test %0d: month_bcd_invalid with cycles", test_num);
        check_month_after_cycles(32'h0000A000, 5, 8'h01, "month_bcd_invalid_cycles");
        
        // Test 11: Valid month with clock cycles should remain valid
        test_num = test_num + 1;
        $display("Test %0d: valid month with cycles", test_num);
        check_month_after_cycles(32'h00000700, 5, 8'h07, "valid_month_cycles");
        
        // Test 12: Boundary - month = 1 (minimum valid)
        test_num = test_num + 1;
        $display("Test %0d: month = 1", test_num);
        check_month_after_write(32'h00000100, 8'h01, "month_1");
        
        // Test 13: Boundary - month = 12 (maximum valid)
        test_num = test_num + 1;
        $display("Test %0d: month = 12", test_num);
        check_month_after_write(32'h00000C00, 8'h0C, "month_12");
        
        // Test 14: month_bcd_invalid - month = 0x20 (BCD tens digit 2, ones digit 0, but 20 > 12)
        test_num = test_num + 1;
        $display("Test %0d: month_bcd_invalid (0x20)", test_num);
        check_month_after_write(32'h00002000, 8'h01, "month_bcd_invalid_20");
        
        // Test 15: month_bcd_invalid - month = 0x99 (BCD invalid)
        test_num = test_num + 1;
        $display("Test %0d: month_bcd_invalid (0x99)", test_num);
        check_month_after_write(32'h00009900, 8'h01, "month_bcd_invalid_99");
        
        // Test 16: Verify day and year are preserved when month is reset
        test_num = test_num + 1;
        $display("Test %0d: day/year preserved on month reset", test_num);
        wb_write(32'h20251215); // year=0x2025, month=0x12, day=0x15
        wb_read(read_data);
        if (read_data[15:8] !== 8'h12) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] setup: Expected month 0x12, got 0x%0h", read_data[15:8]);
        end
        // Now write invalid month but valid day/year
        wb_write(32'h20250015); // year=0x2025, month=0x00, day=0x15
        wb_read(read_data);
        if (read_data[15:8] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month reset: Expected month 0x01, got 0x%0h", read_data[15:8]);
        end
        if (read_data[7:0] !== 8'h15) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] day preserved: Expected day 0x15, got 0x%0h", read_data[7:0]);
        end
        if (read_data[31:16] !== 16'h2025) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] year preserved: Expected year 0x2025, got 0x%0h", read_data[31:16]);
        end
        
        // Test 17: Verify month reset happens on every clock cycle
        test_num = test_num + 1;
        $display("Test %0d: month reset on every cycle", test_num);
        wb_write(32'h00000000); // month = 0
        // Check after 1 cycle
        @(posedge i_clk);
        @(negedge i_clk);
        wb_read(read_data);
        if (read_data[15:8] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month reset after 1 cycle: Expected 0x01, got 0x%0h", read_data[15:8]);
        end
        // Check after another cycle
        @(posedge i_clk);
        @(negedge i_clk);
        wb_read(read_data);
        if (read_data[15:8] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month reset after 2 cycles: Expected 0x01, got 0x%0h", read_data[15:8]);
        end
        
        // All tests passed
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

endmodule
