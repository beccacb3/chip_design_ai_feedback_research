`timescale 1ns/1ps

module tb_REQ_RUNNING_CONTROL;
    // Parameters matching DUT defaults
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
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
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
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            // Wait for ack on posedge
            @(posedge i_clk);
            while (!o_wb_ack) @(posedge i_clk);
            // Deassert on negedge after ack
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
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
            while (!o_wb_ack) @(posedge i_clk);
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for N clock cycles with clock enable
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge i_clk);
            end
        end
    endtask
    
    // Task: Reset DUT with proper timing
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            // Hold reset for multiple clock cycles
            repeat (3) @(posedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            // Wait for reset to fully propagate
            repeat (2) @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Test: start_with_nonzero
    task test_start_with_nonzero;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: start_with_nonzero");
            reset_dut;
            
            // Write non-zero value (10) - should start timer
            wb_write(32'd10);
            
            // Wait one clock with CE to allow decrement
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            
            // Read value - should be 9
            wb_read(read_data);
            if (read_data !== 32'd9) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: Timer did not decrement, expected 9, got %0d", read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test: start_with_zero
    task test_start_with_zero;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: start_with_zero");
            reset_dut;
            
            // Write zero value - should not start timer
            wb_write(32'd0);
            
            // Wait one clock with CE
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            
            // Read value - should still be 0
            wb_read(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: Timer should stay at 0, got %0d", read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test: stop_on_zero_no_reload
    task test_stop_on_zero_no_reload;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: stop_on_zero_no_reload");
            reset_dut;
            
            // Write value 2 with auto-reload disabled (MSB = 0)
            wb_write(32'd2);
            
            // Enable clock and let it count to zero
            i_ce = 1;
            wait_cycles(2); // Should reach zero after 2 clocks
            @(negedge i_clk);
            i_ce = 0;
            
            // Check interrupt is asserted
            if (o_int !== 1) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Interrupt not asserted when timer reaches zero");
            end
            
            // Wait one more clock - timer should stop (not reload)
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            
            // Read value - should be 0 and not decrementing
            wb_read(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer should stay at 0 after reaching zero, got %0d", read_data);
            end
            
            // Wait another clock and verify still 0
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            wb_read(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer should not decrement after stopping, got %0d", read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test: reset_asserted
    task test_reset_asserted;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: reset_asserted");
            reset_dut;
            
            // Start timer with non-zero value
            wb_write(32'd5);
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            
            // Assert reset with proper timing
            i_rst = 1;
            // Hold reset for multiple clock cycles
            repeat (3) @(posedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            // Wait for reset to fully propagate
            repeat (2) @(posedge i_clk);
            @(negedge i_clk);
            
            // Check timer stopped and value reset
            wb_read(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer value should be 0 after reset, got %0d", read_data);
            end
            
            // Verify timer is not running (value stays 0 with CE)
            i_ce = 1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            wb_read(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer should not run after reset, got %0d", read_data);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RUNNING_CONTROL tests...");
        
        // Initialize
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for reset to settle
        repeat (3) @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        repeat (2) @(posedge i_clk);
        @(negedge i_clk);
        
        // Run all tests
        test_start_with_nonzero;
        test_start_with_zero;
        test_stop_on_zero_no_reload;
        test_reset_asserted;
        
        // All tests passed
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Testbench timeout");
    end

endmodule
