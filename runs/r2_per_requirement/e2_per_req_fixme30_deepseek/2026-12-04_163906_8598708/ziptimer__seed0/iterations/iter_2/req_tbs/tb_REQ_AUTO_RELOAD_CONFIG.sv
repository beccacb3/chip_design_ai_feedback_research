`timescale 1ns/1ps

module tb_REQ_AUTO_RELOAD_CONFIG;
    // Parameters matching DUT defaults
    parameter BW = 32;
    parameter RELOADABLE = 1;
    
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
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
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
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Write acknowledge not received");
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
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Read acknowledge not received");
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
            i_ce = 0;
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task: Wait for timer to reach zero and check interrupt
    task wait_for_interrupt;
        begin
            // Wait up to BW+10 cycles for interrupt
            repeat (BW + 10) begin
                @(posedge i_clk);
                if (o_int) begin
                    return;
                end
            end
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not generated within expected time");
        end
    endtask
    
    // Test: reload_enabled_write
    // Verify auto-reload behavior when RELOADABLE=1
    task test_reload_enabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_value;
        logic [BW-1:0] expected_reload;
        
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] Starting reload_enabled_write test");
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write with MSB=1 and non-zero value
        // This should set auto-reload and capture the reload value
        test_value = {1'b1, {(BW-1){1'b0}}, 1'b1}; // MSB=1, value=1
        expected_reload = test_value[BW-2:0]; // Reload value is lower bits
        wb_write(test_value);
        
        // Verify timer value was set via read
        wb_read(read_data);
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write");
        end
        
        // Enable counting and let timer reach zero
        i_ce = 1;
        wait_for_interrupt();
        
        // After interrupt, timer should reload to captured value
        // Wait a few cycles for reload to occur
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be reloaded value
        wb_read(read_data);
        if (read_data[BW-2:0] !== expected_reload) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to captured value (got %0d, expected %0d)", 
                   read_data[BW-2:0], expected_reload);
        end
        
        // Test 2: Write with MSB=1 and different non-zero value
        test_value = {1'b1, 8'hA5, {(BW-10){1'b0}}}; // MSB=1, value=0xA5 shifted
        expected_reload = test_value[BW-2:0];
        wb_write(test_value);
        
        // Verify timer value updated
        wb_read(read_data);
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not updated correctly");
        end
        
        // Let timer reach zero again
        i_ce = 1;
        wait_for_interrupt();
        
        // After interrupt, timer should reload to new captured value
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be new reloaded value
        wb_read(read_data);
        if (read_data[BW-2:0] !== expected_reload) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to new captured value");
        end
        
        // Test 3: Write with MSB=1 and value=0
        // Auto-reload should still be enabled, but reload value is 0
        test_value = {1'b1, {(BW-1){1'b0}}}; // MSB=1, value=0
        expected_reload = 0;
        wb_write(test_value);
        
        // Verify timer value is 0
        wb_read(read_data);
        if (read_data[BW-2:0] !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not zero after write");
        end
        
        // Enable counting - timer is already at 0, should generate interrupt
        i_ce = 1;
        wait_for_interrupt();
        
        // After interrupt, timer should reload to 0 (stays at 0)
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be 0
        wb_read(read_data);
        if (read_data[BW-2:0] !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should reload to 0");
        end
        
        i_ce = 0;
        test_count++;
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write test completed");
    endtask
    
    // Test: reload_disabled_write
    // Verify auto-reload is permanently disabled when RELOADABLE=0
    task test_reload_disabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_value;
        
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] Starting reload_disabled_write test");
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write with MSB=1 and non-zero value
        // Auto-reload should NOT be enabled, timer should not reload
        test_value = {1'b1, 8'hA5, {(BW-10){1'b0}}}; // MSB=1, non-zero value
        wb_write(test_value);
        
        // Verify timer value was set
        wb_read(read_data);
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly");
        end
        
        // Enable counting and let timer reach zero
        i_ce = 1;
        wait_for_interrupt();
        
        // After interrupt, timer should NOT reload (auto-reload disabled)
        // Wait a few cycles
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be 0 (not reloaded)
        wb_read(read_data);
        if (read_data[BW-2:0] !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should not reload when RELOADABLE=0");
        end
        
        // Test 2: Write with MSB=0 and non-zero value
        test_value = {1'b0, 8'h5A, {(BW-10){1'b0}}}; // MSB=0, non-zero value
        wb_write(test_value);
        
        // Verify timer value was set
        wb_read(read_data);
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly with MSB=0");
        end
        
        // Enable counting and let timer reach zero
        i_ce = 1;
        wait_for_interrupt();
        
        // After interrupt, timer should NOT reload
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be 0
        wb_read(read_data);
        if (read_data[BW-2:0] !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should not reload with MSB=0 write");
        end
        
        i_ce = 0;
        test_count++;
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] reload_disabled_write test completed");
    endtask
    
    // Main test flow
    initial begin
        // Wait for reset to complete
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Run tests
        test_reload_enabled_write();
        test_reload_disabled_write();
        
        // All tests passed
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Testbench timeout");
    end

endmodule
