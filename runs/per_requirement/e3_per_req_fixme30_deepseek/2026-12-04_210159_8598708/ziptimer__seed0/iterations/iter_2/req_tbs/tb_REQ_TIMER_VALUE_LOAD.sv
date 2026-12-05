`timescale 1ns/1ps

module tb_REQ_TIMER_VALUE_LOAD;
    parameter BW = 32;
    
    // DUT signals
    logic i_clk = 0;
    logic i_rst = 1;
    logic i_ce = 0;
    logic i_wb_cyc = 0;
    logic i_wb_stb = 0;
    logic i_wb_we = 0;
    logic [BW-1:0] i_wb_data = 0;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench variables
    logic [BW-1:0] expected_value;
    int test_count = 0;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Write acknowledge not asserted");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Read acknowledge not asserted");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to check timer value after write (with CE deasserted)
    task check_timer_value(input [BW-1:0] written_data, input string test_name);
        logic [BW-1:0] read_data;
        begin
            // Ensure CE is deasserted to prevent counting
            i_ce = 0;
            // Write the value
            wb_write(written_data);
            test_count++;
            
            // Read back and verify
            wb_read(read_data);
            if (read_data !== written_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected timer value 0x%0h, got 0x%0h", 
                       test_name, written_data, read_data);
            end
        end
    endtask
    
    // Test 1: Load timer value with auto-reload flag set
    task test_load_timer_value();
        logic [BW-1:0] test_data;
        begin
            $display("Testing load_timer_value scenario...");
            
            // Test with auto-reload flag set (MSB = 1)
            test_data = {1'b1, {(BW-1){1'b0}}, 8'hA5};
            check_timer_value(test_data, "load_timer_value with auto-reload flag");
            
            // Test with auto-reload flag clear
            test_data = 32'h12345678;
            check_timer_value(test_data, "load_timer_value without auto-reload flag");
            
            // Test with all ones
            test_data = {BW{1'b1}};
            check_timer_value(test_data, "load_timer_value all ones");
            
            // Test with alternating pattern
            test_data = 32'hAAAAAAAA;
            check_timer_value(test_data, "load_timer_value alternating pattern");
            
            // Test with random value
            test_data = 32'h5A5A5A5A;
            check_timer_value(test_data, "load_timer_value random pattern");
        end
    endtask
    
    // Test 2: Load zero value
    task test_load_zero_value();
        logic [BW-1:0] read_data;
        begin
            $display("Testing load_zero_value scenario...");
            
            // Write zero value
            i_ce = 0;
            wb_write(32'h0);
            test_count++;
            
            // Read back and verify
            wb_read(read_data);
            if (read_data !== 32'h0) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_zero_value - Expected timer value 0x0, got 0x%0h", read_data);
            end
            
            // Write non-zero value to ensure timer is properly loaded
            wb_write(32'h1);
            test_count++;
            
            // Read back and verify
            wb_read(read_data);
            if (read_data !== 32'h1) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_zero_value - Expected timer value 0x1, got 0x%0h", read_data);
            end
        end
    endtask
    
    // Test 3: Verify timer value load is independent of auto-reload flag
    task test_independent_of_auto_reload();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing independence from auto-reload flag...");
            
            // Write value with auto-reload flag set
            test_data = {1'b1, 31'hDEADBEE};
            i_ce = 0;
            wb_write(test_data);
            test_count++;
            
            // Read back - should get full written value including MSB
            wb_read(read_data);
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] independent_of_auto_reload - Expected 0x%0h, got 0x%0h", 
                       test_data, read_data);
            end
            
            // Write value with auto-reload flag clear
            test_data = {1'b0, 31'h1234567};
            wb_write(test_data);
            test_count++;
            
            // Read back - should get full written value including MSB
            wb_read(read_data);
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] independent_of_auto_reload - Expected 0x%0h, got 0x%0h", 
                       test_data, read_data);
            end
        end
    endtask
    
    // Test 4: Verify timer value load with different bit patterns
    task test_bit_patterns();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing various bit patterns...");
            
            // Test with only LSB set
            test_data = 32'h1;
            check_timer_value(test_data, "bit_pattern LSB only");
            
            // Test with only MSB of data (bit 30) set
            test_data = 32'h40000000;
            check_timer_value(test_data, "bit_pattern MSB data only");
            
            // Test with middle bits set
            test_data = 32'h0000FFFF;
            check_timer_value(test_data, "bit_pattern middle bits");
            
            // Test with upper bits set
            test_data = 32'hFFFF0000;
            check_timer_value(test_data, "bit_pattern upper bits");
        end
    endtask
    
    // Test 5: Verify consecutive writes update timer value
    task test_consecutive_writes();
        logic [BW-1:0] test_data1, test_data2;
        logic [BW-1:0] read_data;
        begin
            $display("Testing consecutive writes...");
            
            // First write
            test_data1 = 32'h11111111;
            i_ce = 0;
            wb_write(test_data1);
            test_count++;
            
            // Second write immediately
            test_data2 = 32'h22222222;
            wb_write(test_data2);
            test_count++;
            
            // Read back - should have second value
            wb_read(read_data);
            if (read_data !== test_data2) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] consecutive_writes - Expected 0x%0h, got 0x%0h", 
                       test_data2, read_data);
            end
            
            // Third write
            test_data1 = 32'h33333333;
            wb_write(test_data1);
            test_count++;
            
            // Read back - should have third value
            wb_read(read_data);
            if (read_data !== test_data1) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] consecutive_writes - Expected 0x%0h, got 0x%0h", 
                       test_data1, read_data);
            end
        end
    endtask
    
    // Test 6: Verify timer value load while timer is running
    task test_load_while_running();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing load while timer running...");
            
            // Start timer with a value
            test_data = 32'h10;
            i_ce = 0;
            wb_write(test_data);
            test_count++;
            
            // Enable clock and let timer run
            i_ce = 1;
            repeat(3) @(posedge i_clk);
            
            // Write new value while timer is running
            test_data = 32'h20;
            wb_write(test_data);
            test_count++;
            
            // Disable clock enable before reading to prevent further counting
            i_ce = 0;
            
            // Read back - should have new value (no counting since CE deasserted)
            wb_read(read_data);
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_while_running - Expected 0x%0h, got 0x%0h", 
                       test_data, read_data);
            end
        end
    endtask
    
    // Test 7: Verify timer value load with clock enable deasserted
    task test_load_with_ce_deasserted();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing load with clock enable deasserted...");
            
            // Ensure clock enable is deasserted
            i_ce = 0;
            
            // Write value
            test_data = 32'hABCDEF01;
            wb_write(test_data);
            test_count++;
            
            // Read back - should have written value
            wb_read(read_data);
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_with_ce_deasserted - Expected 0x%0h, got 0x%0h", 
                       test_data, read_data);
            end
        end
    endtask
    
    // Test 8: Verify timer value load after reset
    task test_load_after_reset();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing load after reset...");
            
            // Assert reset
            i_rst = 1;
            i_ce = 0;
            repeat(2) @(posedge i_clk);
            
            // Deassert reset
            i_rst = 0;
            @(posedge i_clk);
            
            // Write value
            test_data = 32'h0F0F0F0F;
            wb_write(test_data);
            test_count++;
            
            // Read back - should have written value
            wb_read(read_data);
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_after_reset - Expected 0x%0h, got 0x%0h", 
                       test_data, read_data);
            end
        end
    endtask
    
    // Test 9: Verify timer value load with all possible MSB combinations
    task test_msb_combinations();
        logic [BW-1:0] test_data;
        logic [BW-1:0] read_data;
        begin
            $display("Testing MSB combinations...");
            
            // MSB = 0, rest = 0
            test_data = 32'h00000000;
            check_timer_value(test_data, "MSB=0, rest=0");
            
            // MSB = 0, rest = all ones
            test_data = 32'h7FFFFFFF;
            check_timer_value(test_data, "MSB=0, rest=all ones");
            
            // MSB = 1, rest = 0
            test_data = 32'h80000000;
            check_timer_value(test_data, "MSB=1, rest=0");
            
            // MSB = 1, rest = all ones
            test_data = 32'hFFFFFFFF;
            check_timer_value(test_data, "MSB=1, rest=all ones");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset the DUT
        repeat(3) @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        
        // Run all tests
        test_load_timer_value();
        test_load_zero_value();
        test_independent_of_auto_reload();
        test_bit_patterns();
        test_consecutive_writes();
        test_load_while_running();
        test_load_with_ce_deasserted();
        test_load_after_reset();
        test_msb_combinations();
        
        // Report results
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $display("Total checks performed: %0d", test_count);
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Testbench timeout");
    end

endmodule
