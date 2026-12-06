`timescale 1ns/1ps

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW-1;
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
    int test_count = 0;
    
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
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);
    endtask
    
    // Task: Check auto_reload configuration
    task check_auto_reload(input logic expected_reload, input [BW-1:0] expected_value, input string test_name);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data[BW-1] !== expected_reload) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: auto_reload mismatch. Expected %0d, got %0d", 
                   test_name, expected_reload, read_data[BW-1]); end
        end
        if (RELOADABLE && expected_reload && (read_data[BW-2:0] !== expected_value[BW-2:0])) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: reload value mismatch. Expected %0d, got %0d",
                   test_name, expected_value[BW-2:0], read_data[BW-2:0]); end
        end
        if (!RELOADABLE && (read_data[BW-2:0] !== 0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] %s: reload value should be zero when RELOADABLE is disabled",
                   test_name); end
        end
        test_count++;
    endtask
    
    // Task: Reset DUT
    task reset_dut();
        @(posedge i_clk);
        i_rst = 1;
        @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
    endtask
    
    // Test 1: reload_enabled_write (RELOADABLE=1)
    task test_reload_enabled_write();
        logic [BW-1:0] read_data;
        
        // Reset
        reset_dut();
        
        // Write with auto_reload=1 and non-zero value
        wb_write({1'b1, 7'h2A});  // auto_reload=1, value=0x2A
        
        // Check configuration
        check_auto_reload(1'b1, 8'h2A, "reload_enabled_write");
        
        // Write with auto_reload=1 and zero value
        wb_write({1'b1, 7'h00});  // auto_reload=1, value=0
        
        // Check that reload value is zero (spec: only non-zero values are captured)
        check_auto_reload(1'b1, 8'h00, "reload_enabled_write_zero_value");
        
        // Write with auto_reload=0
        wb_write({1'b0, 7'h3C});  // auto_reload=0, value=0x3C
        
        // Check that auto_reload is disabled
        check_auto_reload(1'b0, 8'h3C, "reload_enabled_write_disable");
        
        // Write with auto_reload=1 and non-zero value again
        wb_write({1'b1, 7'h55});  // auto_reload=1, value=0x55
        
        // Check new reload value
        check_auto_reload(1'b1, 8'h55, "reload_enabled_write_update");
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write test completed");
    endtask
    
    // Test 2: reload_disabled_write (RELOADABLE=0)
    task test_reload_disabled_write();
        logic [BW-1:0] read_data;
        
        // Reset
        reset_dut();
        
        // Write with auto_reload=1 (should be ignored)
        wb_write({1'b1, 7'h2A});
        
        // Check that auto_reload is disabled and reload value is zero
        check_auto_reload(1'b0, 8'h00, "reload_disabled_write");
        
        // Write with auto_reload=0
        wb_write({1'b0, 7'h3C});
        
        // Check again
        check_auto_reload(1'b0, 8'h00, "reload_disabled_write_again");
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG] reload_disabled_write test completed");
    endtask
    
    // Main test flow
    initial begin
        // Wait for reset to settle
        @(posedge i_clk);
        i_rst = 0;
        @(posedge i_clk);
        
        if (RELOADABLE) begin
            test_reload_enabled_write();
        end else begin
            test_reload_disabled_write();
        end
        
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_TIMER_COUNTDOWN =====
module tb_REQ_TIMER_COUNTDOWN;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench control
    integer test_count = 0;
    logic [BW-1:0] expected_value;
    logic expected_int;
    
    // Instantiate DUT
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Task: Reset DUT
    task reset_dut();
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
    endtask
    
    // Task: Write to DUT
    task wb_write(input [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        wait(o_wb_ack == 1);
        @(negedge i_clk);
    endtask
    
    // Task: Read from DUT
    task wb_read(output [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        wait(o_wb_ack == 1);
        data = o_wb_data;
        @(negedge i_clk);
    endtask
    
    // Task: Run timer for N cycles and check countdown
    task run_timer_cycles(input integer cycles, input [BW-1:0] start_value);
        integer i;
        logic [BW-1:0] read_data;
        
        for (i = 0; i < cycles; i++) begin
            @(negedge i_clk);
            // Check current value
            wb_read(read_data);
            if (read_data !== expected_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value mismatch at cycle %0d: expected %0d, got %0d", 
                       i, expected_value, read_data); end
            end
            // Check interrupt state
            if (expected_int !== o_int) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt mismatch at cycle %0d: expected %0b, got %0b",
                       i, expected_int, o_int); end
            end
            // Update expected value
            if (expected_value > 0 && !expected_int) begin
                expected_value = expected_value - 1;
            end
            if (expected_value == 0 && !expected_int) begin
                expected_int = 1;
            end
        end
    endtask
    
    // Test 1: countdown_active - Timer counts down normally
    initial begin
        logic [BW-1:0] read_data;
        
        reset_dut();
        test_count++;
        $display("Test %0d: countdown_active", test_count);
        
        // Configure timer with reload disabled (MSB=0) and start value
        wb_write(8'h05);  // Start value 5, no auto-reload
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        // Set expected values
        expected_value = 8'h05;
        expected_int = 0;
        
        // Run for 3 cycles
        run_timer_cycles(3, 8'h05);
        
        // Check final value
        wb_read(read_data);
        if (read_data !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_active final value mismatch: expected 2, got %0d", read_data); end
        end
        
        // Stop timer
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 2: countdown_paused - Timer stops when i_ce is deasserted
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 1 to complete
        wait(test_count == 1);
        test_count++;
        $display("Test %0d: countdown_paused", test_count);
        
        // Configure timer with start value 10
        wb_write(8'h0A);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h0A;
        expected_int = 0;
        
        // Run 2 cycles
        run_timer_cycles(2, 8'h0A);
        
        // Pause timer
        i_ce = 0;
        @(negedge i_clk);
        
        // Check value stays same
        wb_read(read_data);
        if (read_data !== 8'h08) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_paused value changed while paused: expected 8, got %0d", read_data); end
        end
        
        // Run 3 more cycles while paused
        run_timer_cycles(3, 8'h08);
        
        // Check value still same
        wb_read(read_data);
        if (read_data !== 8'h08) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_paused value changed while paused after cycles: expected 8, got %0d", read_data); end
        end
        
        // Resume timer
        i_ce = 1;
        @(negedge i_clk);
        
        // Run 2 more cycles
        run_timer_cycles(2, 8'h08);
        
        // Check value decremented
        wb_read(read_data);
        if (read_data !== 8'h06) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_paused resume value mismatch: expected 6, got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 3: countdown_suspended_on_int - Timer stops at zero when interrupt pending
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 2 to complete
        wait(test_count == 2);
        test_count++;
        $display("Test %0d: countdown_suspended_on_int", test_count);
        
        // Configure timer with start value 3
        wb_write(8'h03);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h03;
        expected_int = 0;
        
        // Run 3 cycles to reach zero
        run_timer_cycles(3, 8'h03);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt not asserted at zero"); end
        end
        
        // Check value stays at zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int value not zero: got %0d", read_data); end
        end
        
        // Run 3 more cycles - value should stay at zero
        run_timer_cycles(3, 8'h00);
        
        // Check value still zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int value changed after interrupt: got %0d", read_data); end
        end
        
        // Check interrupt still asserted
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt deasserted while suspended"); end
        end
        
        // Clear interrupt by writing new value
        wb_write(8'h02);
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt not cleared by write"); end
        end
        
        // Check new value loaded
        wb_read(read_data);
        if (read_data !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int new value not loaded: expected 2, got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 4: Countdown to zero with auto-reload disabled
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 3 to complete
        wait(test_count == 3);
        test_count++;
        $display("Test %0d: countdown_to_zero_no_reload", test_count);
        
        // Configure timer with start value 2, no auto-reload
        wb_write(8'h02);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h02;
        expected_int = 0;
        
        // Run 2 cycles to reach zero
        run_timer_cycles(2, 8'h02);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_to_zero_no_reload interrupt not asserted"); end
        end
        
        // Check value is zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_to_zero_no_reload value not zero: got %0d", read_data); end
        end
        
        // Run 2 more cycles - should stay at zero
        run_timer_cycles(2, 8'h00);
        
        // Check still zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_to_zero_no_reload value changed after zero: got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 5: Countdown with auto-reload enabled
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 4 to complete
        wait(test_count == 4);
        test_count++;
        $display("Test %0d: countdown_with_reload", test_count);
        
        // Configure timer with start value 3, auto-reload enabled (MSB=1)
        wb_write(8'h83);  // MSB=1 enables reload, value=3
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h03;
        expected_int = 0;
        
        // Run 3 cycles to reach zero
        run_timer_cycles(3, 8'h03);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_with_reload interrupt not asserted at zero"); end
        end
        
        // Run 1 more cycle - should reload
        @(negedge i_clk);
        
        // Check value reloaded
        wb_read(read_data);
        if (read_data !== 8'h03) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_with_reload value not reloaded: expected 3, got %0d", read_data); end
        end
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_with_reload interrupt not cleared after reload"); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 6: Countdown with i_ce deasserted at zero
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 5 to complete
        wait(test_count == 5);
        test_count++;
        $display("Test %0d: countdown_ce_deasserted_at_zero", test_count);
        
        // Configure timer with start value 1
        wb_write(8'h01);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h01;
        expected_int = 0;
        
        // Run 1 cycle to reach zero
        run_timer_cycles(1, 8'h01);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero interrupt not asserted"); end
        end
        
        // Deassert i_ce
        i_ce = 0;
        @(negedge i_clk);
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero interrupt not cleared by i_ce deassert"); end
        end
        
        // Check value still zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero value not zero: got %0d", read_data); end
        end
        
        // Reassert i_ce - should not count down from zero
        i_ce = 1;
        @(negedge i_clk);
        
        // Check value still zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero value changed after reassert: got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 7: Countdown with maximum value
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 6 to complete
        wait(test_count == 6);
        test_count++;
        $display("Test %0d: countdown_max_value", test_count);
        
        // Configure timer with maximum value
        wb_write(8'hFF);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'hFF;
        expected_int = 0;
        
        // Run 2 cycles
        run_timer_cycles(2, 8'hFF);
        
        // Check value decremented correctly
        wb_read(read_data);
        if (read_data !== 8'hFD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_max_value mismatch: expected 253, got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 8: Countdown with value 1
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 7 to complete
        wait(test_count == 7);
        test_count++;
        $display("Test %0d: countdown_value_one", test_count);
        
        // Configure timer with value 1
        wb_write(8'h01);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h01;
        expected_int = 0;
        
        // Run 1 cycle
        run_timer_cycles(1, 8'h01);
        
        // Check value is zero and interrupt asserted
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_value_one value not zero: got %0d", read_data); end
        end
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_value_one interrupt not asserted"); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 9: Countdown with value 0 (should not count)
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 8 to complete
        wait(test_count == 8);
        test_count++;
        $display("Test %0d: countdown_value_zero", test_count);
        
        // Configure timer with value 0
        wb_write(8'h00);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h00;
        expected_int = 0;
        
        // Run 2 cycles
        run_timer_cycles(2, 8'h00);
        
        // Check value stays zero
        wb_read(read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_value_zero value changed: got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Test 10: Countdown with consecutive writes
    initial begin
        logic [BW-1:0] read_data;
        
        // Wait for test 9 to complete
        wait(test_count == 9);
        test_count++;
        $display("Test %0d: countdown_consecutive_writes", test_count);
        
        // Configure timer with value 5
        wb_write(8'h05);
        
        // Start timer
        @(negedge i_clk);
        i_ce = 1;
        
        expected_value = 8'h05;
        expected_int = 0;
        
        // Run 2 cycles
        run_timer_cycles(2, 8'h05);
        
        // Write new value while running
        wb_write(8'h0A);
        
        // Check new value loaded
        wb_read(read_data);
        if (read_data !== 8'h0A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_consecutive_writes new value not loaded: expected 10, got %0d", read_data); end
        end
        
        expected_value = 8'h0A;
        expected_int = 0;
        
        // Run 2 more cycles
        run_timer_cycles(2, 8'h0A);
        
        // Check value decremented from new value
        wb_read(read_data);
        if (read_data !== 8'h08) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_consecutive_writes decrement mismatch: expected 8, got %0d", read_data); end
        end
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Final check
    initial begin
        wait(test_count == 10);
        #10;
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
    parameter BW = 32;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack, o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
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
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to process (posedge) and ack to settle (negedge)
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack is asserted
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle following valid bus cycle"); end
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not deasserted after transaction"); end
            end
        end
    endtask
    
    // Task to perform a Wishbone read and check ack
    task wb_read();
        begin
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to process (posedge) and ack to settle (negedge)
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check ack is asserted
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle following valid bus cycle"); end
            end
            
            // Deassert signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // Wait for ack to deassert
            @(posedge i_clk);
            @(negedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not deasserted after transaction"); end
            end
        end
    endtask
    
    // Task to check no ack when no strobe
    task check_no_ack_no_strobe();
        begin
            // Drive cyc without strobe
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 0;
            
            // Wait for DUT to process
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe"); end
            end
            
            // Deassert cyc
            i_wb_cyc = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to check no ack when cyc is low
    task check_no_ack_no_cyc();
        begin
            // Drive strobe without cyc
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to process
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check no ack
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc"); end
            end
            
            // Deassert strobe
            i_wb_stb = 0;
            @(posedge i_clk);
            @(negedge i_clk);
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
        
        // Reset the DUT
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: ack_cycle_strobe - Write operation
        $display("Test: Write operation ack");
        wb_write(32'h00000010);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: Read operation ack");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe, no ack
        $display("Test: No ack without strobe");
        check_no_ack_no_strobe();
        
        // Test 4: no_ack_no_cyc - No cyc, no ack
        $display("Test: No ack without cyc");
        check_no_ack_no_cyc();
        
        // Test 5: Multiple consecutive transactions
        $display("Test: Multiple consecutive transactions");
        wb_write(32'h00000020);
        wb_read();
        wb_write(32'h00000030);
        wb_read();
        
        // Test 6: Back-to-back transactions
        $display("Test: Back-to-back transactions");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000040;
        
        // First transaction ack
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] First transaction ack not asserted"); end
        end
        
        // Start second transaction immediately (keep signals asserted)
        i_wb_data = 32'h00000050;
        
        // Second transaction ack
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Second transaction ack not asserted"); end
        end
        
        // Deassert signals
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        @(negedge i_clk);
        if (o_wb_ack !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after back-to-back transactions"); end
        end
        
        // Test 7: Verify ack for read after write
        $display("Test: Read after write");
        wb_write(32'h00000060);
        wb_read();
        
        // Test 8: Verify no ack when only cyc is asserted (no strobe)
        $display("Test: No ack with cyc but no strobe");
        check_no_ack_no_strobe();
        
        // Test 9: Verify ack with write enable and strobe
        $display("Test: Write with strobe and write enable");
        wb_write(32'h00000070);
        
        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;
    parameter BW = 32;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 0;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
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
    
    // Task to perform a Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during write operation"); end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during read operation"); end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Reset DUT
        i_rst = 1;
        #20;
        i_rst = 0;
        #10;
        
        // Check stall is deasserted after reset
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall not deasserted after reset"); end
        
        // Test stall during various operations
        // 1. Write operation
        wb_write(32'h00000010);
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after write"); end
        
        // 2. Read operation
        wb_read();
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after read"); end
        
        // 3. Multiple consecutive writes
        for (i = 0; i < 5; i = i + 1) begin
            wb_write(32'h00000020 + i);
            if (o_wb_stall !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during consecutive writes"); end
        end
        
        // 4. Write with timer running
        i_ce = 1;
        wb_write(32'h00000030);
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted while timer running"); end
        
        // 5. Read while timer running
        wb_read();
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted while timer running during read"); end
        
        // 6. Write with auto-reload enabled
        wb_write(32'h80000040); // MSB set for auto-reload
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted with auto-reload write"); end
        
        // 7. Read after auto-reload configuration
        wb_read();
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after auto-reload read"); end
        
        // 8. Write with timer at zero
        // Let timer count down to zero
        #100;
        wb_write(32'h00000001);
        #20;
        wb_write(32'h00000002);
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during write near zero"); end
        
        // 9. Continuous stall check during idle
        #50;
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during idle"); end
        
        // 10. Check stall during back-to-back operations
        wb_write(32'h00000010);
        wb_read();
        wb_write(32'h00000020);
        wb_read();
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during back-to-back operations"); end
        
        // Final check
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall not deasserted at end of test"); end
        
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Continuous monitoring of stall signal
    always @(posedge i_clk) begin
        if (o_wb_stall !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted at clock edge"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW-1;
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
    logic [BW-1:0] expected_value;
    logic expected_auto_reload;
    logic [BW-1:0] read_data;
    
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
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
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
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [BW-1:0] expected_value, input expected_auto_reload, input string test_name);
        logic [BW-1:0] expected_data;
        logic [BW-1:0] actual_data;
        begin
            wb_read(actual_data);
            // Construct expected data: MSB = auto_reload, lower bits = timer value
            expected_data = {expected_auto_reload, expected_value[BW-2:0]};
            if (actual_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] %s - Expected 0x%0h, got 0x%0h", test_name, expected_data, actual_data); end
            end
        end
    endtask
    
    // Task to run timer for specified number of clock cycles
    task run_timer(input int cycles);
        begin
            i_ce = 1;
            repeat(cycles) @(negedge i_clk);
            i_ce = 0;
        end
    endtask
    
    // Test sequence
    initial begin
        // Reset sequence
        i_rst = 1;
        repeat(2) @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: read_zero_timer - Timer at zero after reset
        expected_value = 0;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_zero_timer");
        
        // Test 2: read_nonzero_timer - Load timer with non-zero value and read
        // Write to load timer value (without auto_reload bit)
        wb_write(8'h2A); // Load value 0x2A
        @(negedge i_clk);
        expected_value = 8'h2A;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_nonzero_timer");
        
        // Test 3: read_auto_reload_enabled - Enable auto_reload and read
        // Write with MSB set to enable auto_reload
        wb_write(8'h8A); // MSB=1 (auto_reload), value=0x0A
        @(negedge i_clk);
        expected_value = 8'h0A;
        expected_auto_reload = 1;
        check_read_data(expected_value, expected_auto_reload, "read_auto_reload_enabled");
        
        // Test 4: read_auto_reload_disabled - Disable auto_reload and read
        // Write with MSB clear to disable auto_reload
        wb_write(8'h15); // MSB=0 (no auto_reload), value=0x15
        @(negedge i_clk);
        expected_value = 8'h15;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_auto_reload_disabled");
        
        // Test 5: Verify timer decrements and read reflects current value
        // Load value 0x03 with i_ce=0
        wb_write(8'h03);
        @(negedge i_clk);
        // Run timer for exactly 2 cycles
        run_timer(2);
        // After 2 decrements: 0x03 -> 0x02 -> 0x01
        expected_value = 8'h01;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_decremented_timer");
        
        // Test 6: Verify zero padding for smaller timer values
        // Load value 0x01 with auto_reload
        wb_write(8'h81); // MSB=1, value=0x01
        @(negedge i_clk);
        expected_value = 8'h01;
        expected_auto_reload = 1;
        check_read_data(expected_value, expected_auto_reload, "read_small_value_with_auto_reload");
        
        // Test 7: Verify maximum timer value
        wb_write(8'h7F); // MSB=0, value=0x7F (max for 7-bit timer)
        @(negedge i_clk);
        expected_value = 8'h7F;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_max_timer_value");
        
        // Test 8: Verify timer value after reaching zero
        wb_write(8'h01); // Load 1 with i_ce=0
        @(negedge i_clk);
        // Run timer for exactly 1 cycle to reach zero
        run_timer(1);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        check_read_data(expected_value, expected_auto_reload, "read_zero_after_countdown");
        
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_AUTO_RELOAD_CONFIG u_REQ_AUTO_RELOAD_CONFIG();
    tb_REQ_TIMER_COUNTDOWN u_REQ_TIMER_COUNTDOWN();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_AUTO_RELOAD_CONFIG.__req_done && u_REQ_TIMER_COUNTDOWN.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
