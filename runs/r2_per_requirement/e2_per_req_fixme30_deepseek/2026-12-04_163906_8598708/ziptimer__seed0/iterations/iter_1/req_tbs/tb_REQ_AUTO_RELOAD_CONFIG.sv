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
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Test: reload_enabled_write
    // Verify auto-reload flag and reload value are captured correctly
    // when writing with MSB set and non-zero timer value
    task test_reload_enabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_value;
        
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] Starting reload_enabled_write test");
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write with MSB=1 and non-zero value
        // MSB set means auto-reload enabled, value should be captured as reload value
        test_value = {1'b1, {(BW-1){1'b0}}, 1'b1}; // MSB=1, value=1
        wb_write(test_value);
        
        // Read back to verify auto-reload flag is set
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1");
        end
        
        // Verify timer value was set
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write");
        end
        
        // Test 2: Write with MSB=1 and different non-zero value
        test_value = {1'b1, {(BW-1){1'b1}}}; // MSB=1, all ones
        wb_write(test_value);
        
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag lost after second write");
        end
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not updated correctly");
        end
        
        // Test 3: Write with MSB=1 and value=0 (should still set auto-reload)
        test_value = {1'b1, {(BW-1){1'b0}}}; // MSB=1, value=0
        wb_write(test_value);
        
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set with zero value");
        end
        
        // Test 4: Verify reload value is captured correctly
        // Write a specific value with MSB=1, then check timer reloads to that value
        test_value = {1'b1, 8'hA5, {(BW-10){1'b0}}}; // MSB=1, value=0xA5 shifted
        wb_write(test_value);
        
        // Enable counting and let timer reach zero
        i_ce = 1;
        // Wait for timer to count down to zero
        repeat (BW) @(posedge i_clk);
        // Check that interrupt was generated
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not generated when timer reaches zero");
        end
        
        // After interrupt, timer should reload if auto-reload is enabled
        // Wait a few more cycles
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be reloaded value
        wb_read(read_data);
        if (read_data[BW-2:0] !== test_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to captured value");
        end
        
        i_ce = 0;
        test_count++;
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write test completed");
    endtask
    
    // Test: reload_disabled_write
    // Verify auto-reload is permanently disabled when RELOADABLE=0
    // and reload value is zero
    task test_reload_disabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_value;
        
        $display("INFO: [REQ_AUTO_RELOAD_CONFIG] Starting reload_disabled_write test");
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write with MSB=1 - should not enable auto-reload
        test_value = {1'b1, {(BW-1){1'b1}}}; // MSB=1, all ones
        wb_write(test_value);
        
        // Read back - auto-reload flag should be 0
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag should be 0 when RELOADABLE=0");
        end
        
        // Test 2: Write with MSB=0 - should also not enable auto-reload
        test_value = {1'b0, {(BW-1){1'b1}}}; // MSB=0, all ones
        wb_write(test_value);
        
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag should remain 0");
        end
        
        // Test 3: Verify reload value is zero
        // Write a non-zero value with MSB=1
        test_value = {1'b1, 8'hA5, {(BW-10){1'b0}}};
        wb_write(test_value);
        
        // Enable counting and let timer reach zero
        i_ce = 1;
        repeat (BW) @(posedge i_clk);
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not generated when timer reaches zero");
        end
        
        // After interrupt, timer should NOT reload (auto-reload disabled)
        // Wait a few cycles
        repeat (2) @(posedge i_clk);
        
        // Read current value - should be 0 (not reloaded)
        wb_read(read_data);
        if (read_data[BW-2:0] !== 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should not reload when RELOADABLE=0");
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
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Testbench timeout");
    end

endmodule
