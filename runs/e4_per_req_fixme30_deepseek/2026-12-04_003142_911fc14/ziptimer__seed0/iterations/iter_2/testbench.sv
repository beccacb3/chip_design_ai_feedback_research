`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;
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
    
    // Task to perform a write operation with proper ack wait
    task do_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            // Wait for acknowledge
            wait(o_wb_ack == 1);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a read operation with proper ack wait
    task do_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            // Wait for acknowledge
            wait(o_wb_ack == 1);
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to reset the DUT
    task do_reset;
        begin
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Task to check write detection with all signals asserted
    task check_wb_write_asserted;
        reg [BW-1:0] read_data;
        begin
            // Reset the timer
            do_reset();
            
            // Disable counting during write check
            i_ce = 0;
            
            // Write a value with auto-reload enabled (MSB set)
            do_write(32'h8000_0005);
            
            // Read back the value to verify write was detected
            do_read(read_data);
            
            // Check that the value was written
            if (read_data !== 32'h8000_0005) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with all signals asserted not detected - read data = %h, expected %h", read_data, 32'h8000_0005); end
            end
            
            // Enable counting and verify timer decrements
            i_ce = 1;
            @(negedge i_clk);
            @(negedge i_clk);
            i_ce = 0;
            
            // Read back - should have decremented by 2
            do_read(read_data);
            if (read_data !== 32'h8000_0003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer not running after write - read data = %h, expected %h", read_data, 32'h8000_0003); end
            end
            
            test_count = test_count + 1;
            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_asserted scenario");
        end
    endtask
    
    // Task to check write detection with signals deasserted
    task check_wb_write_deasserted;
        reg [BW-1:0] read_data;
        reg [BW-1:0] expected_value;
        begin
            // Reset the timer
            do_reset();
            
            // Disable counting during write checks
            i_ce = 0;
            
            // Write initial value
            do_write(32'h0000_000A);
            
            // Read back to verify
            do_read(read_data);
            if (read_data !== 32'h0000_000A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed - read data = %h, expected %h", read_data, 32'h0000_000A); end
            end
            
            // Attempt write with cyc=0, stb=1, we=1 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h0000_00FF;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Read back - should still be 0xA
            do_read(read_data);
            if (read_data !== 32'h0000_000A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with cyc=0 - read data = %h, expected %h", read_data, 32'h0000_000A); end
            end
            
            // Attempt write with cyc=1, stb=0, we=1 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h0000_00EE;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Read back - should still be 0xA
            do_read(read_data);
            if (read_data !== 32'h0000_000A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with stb=0 - read data = %h, expected %h", read_data, 32'h0000_000A); end
            end
            
            // Attempt write with cyc=1, stb=1, we=0 (should NOT be detected)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h0000_00DD;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_data = 0;
            
            // Read back - should still be 0xA
            do_read(read_data);
            if (read_data !== 32'h0000_000A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected with we=0 - read data = %h, expected %h", read_data, 32'h0000_000A); end
            end
            
            test_count = test_count + 1;
            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_deasserted scenario");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for reset
        #20;
        i_rst = 0;
        #10;
        
        // Run test scenarios
        check_wb_write_asserted();
        check_wb_write_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW-1;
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
    reg [BW-1:0] expected_reload;
    reg expected_auto_reload;
    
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Write operation did not get acknowledged"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Read operation did not get acknowledged"); end
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task to check auto_reload configuration
    task check_auto_reload_config(input [BW-1:0] written_data, input [BW-1:0] expected_reload_val, input expected_auto_reload_val);
        reg [BW-1:0] read_data;
        begin
            // Perform write
            wb_write(written_data);
            
            // Read back and check
            wb_read(read_data);
            
            // Check auto_reload flag (MSB)
            if (read_data[BW-1] !== expected_auto_reload_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag mismatch. Expected %0d, got %0d", 
                       expected_auto_reload_val, read_data[BW-1]); end
            end
            
            // Check reload value (lower bits)
            if (read_data[BW-2:0] !== expected_reload_val[BW-2:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value mismatch. Expected %0d, got %0d", 
                       expected_reload_val[BW-2:0], read_data[BW-2:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenario: reload_enabled_write
    task test_reload_enabled_write();
        begin
            $display("Testing reload_enabled_write scenario...");
            
            // Test 1: Write with auto-reload enabled and non-zero timer value
            // MSB=1 (auto-reload enabled), lower bits = 0x2A (non-zero)
            check_auto_reload_config(8'hAA, 8'h2A, 1'b1);
            
            // Test 2: Write with auto-reload enabled and zero timer value
            // MSB=1, lower bits = 0x00 (zero)
            check_auto_reload_config(8'h80, 8'h00, 1'b1);
            
            // Test 3: Write with auto-reload enabled and max timer value
            // MSB=1, lower bits = 0x7F (max)
            check_auto_reload_config(8'hFF, 8'h7F, 1'b1);
            
            // Test 4: Write with auto-reload disabled but non-zero value
            // MSB=0, lower bits = 0x3C
            check_auto_reload_config(8'h3C, 8'h3C, 1'b0);
            
            // Test 5: Write with auto-reload disabled and zero value
            // MSB=0, lower bits = 0x00
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
            
            // Test 6: Write with auto-reload enabled, then disabled
            // First enable with value
            check_auto_reload_config(8'hA5, 8'h25, 1'b1);
            // Then disable with different value
            check_auto_reload_config(8'h4A, 8'h4A, 1'b0);
            
            // Test 7: Write with auto-reload enabled, then enabled again with different value
            check_auto_reload_config(8'hB3, 8'h33, 1'b1);
            check_auto_reload_config(8'hC6, 8'h46, 1'b1);
        end
    endtask
    
    // Test scenario: reload_disabled_write (RELOADABLE=0)
    task test_reload_disabled_write();
        begin
            $display("Testing reload_disabled_write scenario...");
            
            // Test 1: Write with MSB=1 (would enable auto-reload if RELOADABLE=1)
            // But since RELOADABLE=0, auto-reload should be permanently disabled
            check_auto_reload_config(8'hA5, 8'h00, 1'b0);
            
            // Test 2: Write with MSB=0
            check_auto_reload_config(8'h3C, 8'h00, 1'b0);
            
            // Test 3: Write with all ones
            check_auto_reload_config(8'hFF, 8'h00, 1'b0);
            
            // Test 4: Write with all zeros
            check_auto_reload_config(8'h00, 8'h00, 1'b0);
        end
    endtask
    
    // Initial reset sequence
    task reset_dut();
        begin
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset DUT
        reset_dut();
        
        // Run tests based on RELOADABLE parameter
        if (RELOADABLE == 1) begin
            test_reload_enabled_write();
        end else begin
            test_reload_disabled_write();
        end
        
        // Check stall signal is always 0
        if (o_wb_stall !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Stall signal should always be 0"); end
        end
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;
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
            @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for interrupt with timeout
    task wait_for_interrupt(input integer timeout_cycles);
        integer cycles;
        begin
            cycles = 0;
            while (!o_int && cycles < timeout_cycles) begin
                @(posedge i_clk);
                cycles = cycles + 1;
            end
        end
    endtask
    
    // Task: Check interrupt asserted
    task check_interrupt_asserted(input string test_name);
        begin
            if (!o_int) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Interrupt not asserted when expected", test_name); end
            end
        end
    endtask
    
    // Task: Check interrupt cleared
    task check_interrupt_cleared(input string test_name);
        begin
            if (o_int) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Interrupt not cleared when expected", test_name); end
            end
        end
    endtask
    
    // Task: Reset DUT
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Test 1: Interrupt asserted when timer reaches zero (no auto-reload)
    task test_interrupt_asserted;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_asserted");
            reset_dut();
            
            // Configure timer with value 3 (no auto-reload, MSB=0)
            wb_write(32'h00000003);
            
            // Start timer with a write that does NOT set auto-reload
            wb_write(32'h00000003);
            
            // Enable clock
            i_ce = 1;
            
            // Wait for interrupt (should occur after 3 clock cycles)
            wait_for_interrupt(10);
            
            // Check interrupt is asserted
            check_interrupt_asserted("interrupt_asserted");
            
            // Verify timer value is 0 (no auto-reload, so it should stay at 0)
            wb_read(read_data);
            if (read_data[BW-1:0] != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted - Timer value not 0 after reaching terminal count"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Interrupt cleared by reset
    task test_interrupt_cleared_reset;
        begin
            $display("  Test: interrupt_cleared_reset");
            reset_dut();
            
            // Configure and start timer (no auto-reload)
            wb_write(32'h00000002);
            wb_write(32'h00000002);
            i_ce = 1;
            
            // Wait for interrupt
            wait_for_interrupt(10);
            check_interrupt_asserted("interrupt_cleared_reset");
            
            // Apply reset
            i_rst = 1;
            @(negedge i_clk);
            @(negedge i_clk);
            
            // Check interrupt is cleared
            check_interrupt_cleared("interrupt_cleared_reset");
            
            // Release reset
            i_rst = 0;
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Interrupt cleared when clock enable is deasserted
    task test_interrupt_cleared_no_ce;
        begin
            $display("  Test: interrupt_cleared_no_ce");
            reset_dut();
            
            // Configure and start timer (no auto-reload)
            wb_write(32'h00000002);
            wb_write(32'h00000002);
            i_ce = 1;
            
            // Wait for interrupt
            wait_for_interrupt(10);
            check_interrupt_asserted("interrupt_cleared_no_ce");
            
            // Deassert clock enable
            i_ce = 0;
            @(negedge i_clk);
            @(negedge i_clk);
            
            // Check interrupt is cleared
            check_interrupt_cleared("interrupt_cleared_no_ce");
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Interrupt cleared by Wishbone write (per specification)
    task test_interrupt_cleared_by_write;
        begin
            $display("  Test: interrupt_cleared_by_write");
            reset_dut();
            
            // Configure and start timer (no auto-reload)
            wb_write(32'h00000002);
            wb_write(32'h00000002);
            i_ce = 1;
            
            // Wait for interrupt
            wait_for_interrupt(10);
            check_interrupt_asserted("interrupt_cleared_by_write");
            
            // Perform a write operation (should clear interrupt per spec)
            wb_write(32'h00000005);
            
            // Check interrupt is cleared after write
            check_interrupt_cleared("interrupt_cleared_by_write");
            
            // Clean up
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Interrupt with auto-reload (periodic interrupts)
    task test_interrupt_auto_reload;
        integer interrupt_count;
        begin
            $display("  Test: interrupt_auto_reload");
            reset_dut();
            
            // Configure with auto-reload enabled (MSB=1) and value 2
            wb_write(32'h80000002);
            
            // Start timer (auto-reload already configured)
            wb_write(32'h80000002);
            i_ce = 1;
            
            // Count interrupts over 10 clock cycles
            interrupt_count = 0;
            repeat (10) begin
                @(posedge i_clk);
                if (o_int) begin
                    interrupt_count = interrupt_count + 1;
                end
            end
            
            // Should have at least 3 interrupts (at cycles 2, 4, 6, 8)
            if (interrupt_count < 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_auto_reload - Expected at least 3 interrupts, got %0d", interrupt_count); end
            end
            
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: No interrupt when timer not running
    task test_no_interrupt_when_stopped;
        begin
            $display("  Test: no_interrupt_when_stopped");
            reset_dut();
            
            // Configure timer but don't start it
            wb_write(32'h00000002);
            
            // Enable clock but timer not running
            i_ce = 1;
            
            // Wait some cycles
            repeat (5) @(posedge i_clk);
            
            // Check no interrupt
            check_interrupt_cleared("no_interrupt_when_stopped");
            
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Interrupt with clock enable gating
    task test_interrupt_ce_gating;
        begin
            $display("  Test: interrupt_ce_gating");
            reset_dut();
            
            // Configure and start timer (no auto-reload)
            wb_write(32'h00000003);
            wb_write(32'h00000003);
            
            // Run for 1 cycle with CE
            i_ce = 1;
            @(posedge i_clk);
            
            // Disable CE for 2 cycles
            i_ce = 0;
            repeat (2) @(posedge i_clk);
            
            // Re-enable CE
            i_ce = 1;
            
            // Wait for interrupt (should occur after 2 more cycles)
            wait_for_interrupt(10);
            check_interrupt_asserted("interrupt_ce_gating");
            
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INTERRUPT_GENERATION tests");
        
        // Run all tests
        test_interrupt_asserted;
        test_interrupt_cleared_reset;
        test_interrupt_cleared_no_ce;
        test_interrupt_cleared_by_write;
        test_interrupt_auto_reload;
        test_no_interrupt_when_stopped;
        test_interrupt_ce_gating;
        
        // All tests passed
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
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
    
    // Task to perform a Wishbone write and check ack
    task wb_write(input [BW-1:0] data);
        begin
            // Present bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to sample and update ack
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack at next posedge (after DUT output settles)
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle after valid bus cycle"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read and check ack
    task wb_read();
        begin
            // Present bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to sample and update ack
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack at next posedge (after DUT output settles)
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle after valid bus cycle"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check no ack when no strobe
    task check_no_ack_no_strobe();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h00000010;
            
            // Wait for DUT to sample
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to check no ack when no cycle
    task check_no_ack_no_cycle();
        begin
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000020;
            
            // Wait for DUT to sample
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cycle"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to check ack deassertion after bus cycle ends
    task check_ack_deassertion();
        begin
            // Perform write
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000030;
            
            // Wait for ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after bus cycle ends"); end
            end
        end
    endtask
    
    // Task to check ack for consecutive transactions
    task check_consecutive_acks();
        begin
            // First write
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000040;
            
            // Wait for first ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] First write ack not asserted"); end
            end
            
            // Second write immediately (keep bus active)
            @(negedge i_clk);
            i_wb_data = 32'h00000050;
            
            // Wait for second ack
            @(posedge i_clk);
            @(negedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Second write ack not asserted"); end
            end
            
            // End bus cycle
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Initial reset sequence
    initial begin
        // Apply reset
        i_rst = 1;
        repeat (3) @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        
        // Test 1: ack_cycle_strobe - Write operation
        $display("Testing write ack with cycle and strobe...");
        wb_write(32'h00000001);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Testing read ack with cycle and strobe...");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe
        $display("Testing no ack without strobe...");
        check_no_ack_no_strobe();
        
        // Test 4: no_ack_no_cycle - No cycle
        $display("Testing no ack without cycle...");
        check_no_ack_no_cycle();
        
        // Test 5: Ack deassertion after bus cycle
        $display("Testing ack deassertion...");
        check_ack_deassertion();
        
        // Test 6: Consecutive transactions
        $display("Testing consecutive acks...");
        check_consecutive_acks();
        
        // Test 7: Verify stall is always 0
        if (o_wb_stall !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Stall signal should always be 0"); end
        end
        
        // Test 8: Verify ack is 0 after reset
        i_rst = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        @(posedge i_clk);
        if (o_wb_ack !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack should be 0 after reset"); end
        end
        i_rst = 0;
        
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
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
    
    // DUT instantiation
    ziptimer #(.BW(BW), .VW(VW), .RELOADABLE(RELOADABLE)) dut (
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
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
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
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 0;
        i_wb_stb = 0;
    endtask
    
    // Task to wait for interrupt
    task wait_for_interrupt();
        wait(o_int == 1);
        @(negedge i_clk);
    endtask
    
    // Test variables
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-1:0] test_value;
    
    // Main test sequence
    initial begin
        // Reset sequence
        @(negedge i_clk);
        i_rst = 1;
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: read_zero_timer
        // Write 0 to timer (auto-reload disabled)
        wb_write(8'h00);
        // Read back and verify
        wb_read(read_data);
        expected_data = 8'h00; // auto_reload=0, value=0
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 2: read_nonzero_timer
        // Write 0x55 to timer (auto-reload disabled)
        wb_write(8'h55);
        // Read back and verify
        wb_read(read_data);
        expected_data = 8'h55; // auto_reload=0, value=0x55
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 3: read_auto_reload_enabled
        // Write with auto-reload enabled (MSB=1)
        test_value = 8'hA5; // 0xA5 = 1010_0101, MSB=1
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=1, value=0x25
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test 4: read_auto_reload_disabled
        // Write with auto-reload disabled (MSB=0)
        test_value = 8'h25; // 0x25 = 0010_0101, MSB=0
        wb_write(test_value);
        // Read back and verify
        wb_read(read_data);
        expected_data = test_value; // auto_reload=0, value=0x25
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: expected %h, got %h", expected_data, read_data); end
        end
        
        // Additional test: verify timer value changes after counting
        // Write 0x03 (auto-reload disabled)
        wb_write(8'h03);
        // Enable counting
        i_ce = 1;
        // Wait 2 clock cycles for countdown
        repeat(2) @(negedge i_clk);
        i_ce = 0;
        // Read back and verify countdown occurred
        wb_read(read_data);
        expected_data = 8'h01; // Counted down from 3 to 1
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_countdown: expected %h, got %h", expected_data, read_data); end
        end
        
        // Test auto-reload with countdown
        // Write 0x82 (auto-reload enabled, value=2)
        wb_write(8'h82);
        // Enable counting
        i_ce = 1;
        // Wait for interrupt (counts down to 0)
        wait_for_interrupt();
        i_ce = 0;
        // Read back - should show reloaded value
        wb_read(read_data);
        expected_data = 8'h82; // auto_reload=1, value=2 (reloaded)
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_after_reload: expected %h, got %h", expected_data, read_data); end
        end
        
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected failures
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_AUTO_RELOAD_CONFIG u_REQ_AUTO_RELOAD_CONFIG();
    tb_REQ_INTERRUPT_GENERATION u_REQ_INTERRUPT_GENERATION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_AUTO_RELOAD_CONFIG.__req_done && u_REQ_INTERRUPT_GENERATION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
