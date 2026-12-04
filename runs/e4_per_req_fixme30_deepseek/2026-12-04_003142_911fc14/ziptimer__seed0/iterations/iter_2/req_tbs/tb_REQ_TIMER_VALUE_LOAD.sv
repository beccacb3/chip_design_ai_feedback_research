`timescale 1ns/1ps

module tb_REQ_TIMER_VALUE_LOAD;
    parameter BW = 32;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Write acknowledge not asserted");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Read acknowledge not asserted");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Check timer value after write (with i_ce=0 to prevent decrement)
    task check_timer_value(input [BW-1:0] expected, input string test_name);
        reg [BW-1:0] read_data;
        begin
            i_ce = 0;  // Ensure timer is not running during read
            wb_read(read_data);
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected 0x%0h, got 0x%0h", 
                       test_name, expected, read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: load_timer_value - Load non-zero timer value
    task test_load_timer_value();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'hA5A5_1234;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value");
        end
    endtask
    
    // Test 2: load_zero_value - Load zero timer value
    task test_load_zero_value();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h0000_0000;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value");
        end
    endtask
    
    // Test 3: Verify load with auto_reload flag set (MSB=1)
    task test_load_with_auto_reload();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h8000_00FF;  // MSB set, full value loaded
            wb_write(test_value);
            check_timer_value(test_value, "load_with_auto_reload");
        end
    endtask
    
    // Test 4: Verify load with auto_reload flag clear (MSB=0)
    task test_load_without_auto_reload();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h7FFF_00FF;  // MSB clear, full value loaded
            wb_write(test_value);
            check_timer_value(test_value, "load_without_auto_reload");
        end
    endtask
    
    // Test 5: Verify multiple consecutive loads
    task test_multiple_loads();
        reg [BW-1:0] test_values [0:3];
        integer i;
        begin
            test_values[0] = 32'h0000_0001;
            test_values[1] = 32'hFFFF_FFFF;
            test_values[2] = 32'h0000_0000;
            test_values[3] = 32'h1234_5678;
            
            for (i = 0; i < 4; i = i + 1) begin
                wb_write(test_values[i]);
                check_timer_value(test_values[i], "multiple_loads");
            end
        end
    endtask
    
    // Test 6: Verify load while timer is running (with i_ce=1)
    task test_load_while_running();
        reg [BW-1:0] test_value;
        reg [BW-1:0] read_data;
        begin
            // Start timer with initial value
            test_value = 32'h0000_0010;
            wb_write(test_value);
            
            // Enable clock enable and let timer run
            i_ce = 1;
            repeat (3) @(posedge i_clk);
            
            // Load new value while running
            test_value = 32'h0000_0020;
            wb_write(test_value);
            
            // Disable clock enable before reading to prevent further decrement
            i_ce = 0;
            
            // Read back - should be the loaded value (no decrement since i_ce=0)
            wb_read(read_data);
            if (read_data !== test_value) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_while_running - Expected 0x%0h, got 0x%0h", 
                       test_value, read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Verify load with maximum value
    task test_load_max_value();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'hFFFF_FFFF;
            wb_write(test_value);
            check_timer_value(test_value, "load_max_value");
        end
    endtask
    
    // Test 8: Verify load with minimum non-zero value
    task test_load_min_value();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h0000_0001;
            wb_write(test_value);
            check_timer_value(test_value, "load_min_value");
        end
    endtask
    
    // Test 9: Verify load with random values
    task test_load_random_values();
        reg [BW-1:0] test_value;
        integer i;
        begin
            for (i = 0; i < 5; i = i + 1) begin
                test_value = $random;
                wb_write(test_value);
                check_timer_value(test_value, "random_load");
            end
        end
    endtask
    
    // Test 10: Verify load with all bits set except MSB
    task test_load_all_but_msb();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h7FFF_FFFF;
            wb_write(test_value);
            check_timer_value(test_value, "load_all_but_msb");
        end
    endtask
    
    // Test 11: Verify load with only MSB set
    task test_load_only_msb();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'h8000_0000;
            wb_write(test_value);
            check_timer_value(test_value, "load_only_msb");
        end
    endtask
    
    // Test 12: Verify load with alternating pattern
    task test_load_alternating();
        reg [BW-1:0] test_value;
        begin
            test_value = 32'hAAAA_5555;
            wb_write(test_value);
            check_timer_value(test_value, "load_alternating");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset sequence
        i_rst = 1;
        repeat (2) @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        
        // Run all tests
        test_load_timer_value();
        test_load_zero_value();
        test_load_with_auto_reload();
        test_load_without_auto_reload();
        test_multiple_loads();
        test_load_while_running();
        test_load_max_value();
        test_load_min_value();
        test_load_random_values();
        test_load_all_but_msb();
        test_load_only_msb();
        test_load_alternating();
        
        // Report results
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Testbench timeout");
    end

endmodule
