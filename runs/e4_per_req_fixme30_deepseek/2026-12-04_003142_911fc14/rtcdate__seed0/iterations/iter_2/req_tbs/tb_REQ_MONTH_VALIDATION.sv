module tb_REQ_MONTH_VALIDATION;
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
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] %s: Expected month %0d, got %0d", 
                       scenario, expected, read_data[15:8]);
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
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_immediate: Expected month 1, got %0d", read_data[15:8]);
            end
            // Wait a few cycles and check again
            repeat(3) @(posedge i_clk);
            #1;
            wb_read(read_data);
            if (read_data[15:8] !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_after_cycles: Expected month 1, got %0d", read_data[15:8]);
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
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] month_zero_with_ppd: Expected month 1, got %0d", read_data[15:8]);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Testbench timeout");
    end

endmodule
