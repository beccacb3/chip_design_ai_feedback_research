`timescale 1ns/1ps

module tb_REQ_TIMER_VALUE_LOAD;
    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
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
    reg [BW-1:0] expected_value;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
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
    
    // Task: Reset DUT
    task reset_dut;
        begin
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Check timer value after write
    task check_timer_value(input [BW-1:0] written_data, input string test_name);
        reg [BW-1:0] read_data;
        begin
            // Write the value
            wb_write(written_data);
            test_count = test_count + 1;
            
            // Read back and verify
            wb_read(read_data);
            if (read_data !== written_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected 0x%0h, got 0x%0h", 
                       test_name, written_data, read_data);
            end
            
            // Also verify timer is not running (value should be stable)
            @(posedge i_clk);
            #1;
            wb_read(read_data);
            if (read_data !== written_data) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Timer value changed unexpectedly", test_name);
            end
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: load_timer_value - Load a non-zero value
        $display("Test: load_timer_value - Loading 0x12345678");
        check_timer_value(32'h12345678, "load_timer_value");
        
        // Test 2: load_timer_value - Load another non-zero value
        $display("Test: load_timer_value - Loading 0xDEADBEEF");
        check_timer_value(32'hDEADBEEF, "load_timer_value");
        
        // Test 3: load_timer_value - Load value with MSB set (auto_reload flag)
        $display("Test: load_timer_value - Loading 0x80000001");
        check_timer_value(32'h80000001, "load_timer_value");
        
        // Test 4: load_zero_value - Load zero
        $display("Test: load_zero_value - Loading 0x00000000");
        check_timer_value(32'h00000000, "load_zero_value");
        
        // Test 5: load_timer_value - Load maximum value
        $display("Test: load_timer_value - Loading 0xFFFFFFFF");
        check_timer_value(32'hFFFFFFFF, "load_timer_value");
        
        // Test 6: load_zero_value - Load zero again after non-zero
        $display("Test: load_zero_value - Loading 0x00000000 again");
        check_timer_value(32'h00000000, "load_zero_value");
        
        // Test 7: Verify timer value is loaded regardless of auto_reload flag
        // Write with auto_reload flag set (MSB=1) and verify value loaded
        $display("Test: load_timer_value - Loading 0x80000000 (auto_reload set)");
        check_timer_value(32'h80000000, "load_timer_value");
        
        // Test 8: Verify timer value is loaded regardless of auto_reload flag
        // Write with auto_reload flag clear (MSB=0) and verify value loaded
        $display("Test: load_timer_value - Loading 0x7FFFFFFF (auto_reload clear)");
        check_timer_value(32'h7FFFFFFF, "load_timer_value");
        
        // Test 9: Verify timer value is loaded even when timer is running
        // Start timer with a value
        wb_write(32'h00000010);
        i_ce = 1;
        // Let it count down a bit
        repeat(5) @(posedge i_clk);
        // Write new value while running
        wb_write(32'h00000020);
        // Read back and verify
        wb_read(expected_value);
        if (expected_value !== 32'h00000020) begin
            $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_timer_value - Timer value not loaded while running");
        end
        i_ce = 0;
        
        // Test 10: Verify timer value is loaded even when interrupt is pending
        // Load small value and let it reach zero
        wb_write(32'h00000001);
        i_ce = 1;
        repeat(2) @(posedge i_clk);
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Interrupt not asserted");
        end
        // Write new value while interrupt is pending
        wb_write(32'h00000040);
        // Read back and verify
        wb_read(expected_value);
        if (expected_value !== 32'h00000040) begin
            $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] load_timer_value - Timer value not loaded with interrupt pending");
        end
        i_ce = 0;
        
        // All tests passed
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Simulation timeout");
    end

endmodule
