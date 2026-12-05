`timescale 1ns/1ps

module tb_REQ_TIMER_COUNTDOWN;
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
    
    // Task: Run timer for N cycles without bus interference
    task run_timer_cycles(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i++) begin
            @(negedge i_clk);
            // Check interrupt state during countdown
            if (expected_int !== o_int) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt mismatch at cycle %0d: expected %0b, got %0b",
                       i, expected_int, o_int);
            end
            // Update expected value based on countdown conditions
            if (i_ce && !expected_int && expected_value > 0) begin
                expected_value = expected_value - 1;
            end
            // Set interrupt when reaching zero
            if (i_ce && !expected_int && expected_value == 0) begin
                expected_int = 1;
            end
        end
    endtask
    
    // Task: Verify current timer value
    task check_timer_value(input [BW-1:0] expected, input string test_name);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data !== expected) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s value mismatch: expected %0d, got %0d", 
                   test_name, expected, read_data);
        end
    endtask
    
    // Test 1: countdown_active - Timer counts down normally
    initial begin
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
        
        // Run for 3 cycles without bus interference
        run_timer_cycles(3);
        
        // Check final value
        check_timer_value(8'h02, "countdown_active final");
        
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
        run_timer_cycles(2);
        
        // Pause timer
        i_ce = 0;
        @(negedge i_clk);
        
        // Check value stays same
        check_timer_value(8'h08, "countdown_paused value");
        
        // Run 3 more cycles while paused
        run_timer_cycles(3);
        
        // Check value still same
        check_timer_value(8'h08, "countdown_paused after cycles");
        
        // Resume timer
        i_ce = 1;
        @(negedge i_clk);
        
        // Run 2 more cycles
        run_timer_cycles(2);
        
        // Check value decremented
        check_timer_value(8'h06, "countdown_paused resume");
        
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
        run_timer_cycles(3);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt not asserted at zero");
        end
        
        // Check value stays at zero
        check_timer_value(8'h00, "countdown_suspended_on_int value");
        
        // Run 3 more cycles - value should stay at zero
        run_timer_cycles(3);
        
        // Check value still zero
        check_timer_value(8'h00, "countdown_suspended_on_int after cycles");
        
        // Check interrupt still asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt deasserted while suspended");
        end
        
        // Clear interrupt by writing new value
        wb_write(8'h02);
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int interrupt not cleared by write");
        end
        
        // Check new value loaded
        check_timer_value(8'h02, "countdown_suspended_on_int new value");
        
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
        run_timer_cycles(2);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_to_zero_no_reload interrupt not asserted");
        end
        
        // Check value is zero
        check_timer_value(8'h00, "countdown_to_zero_no_reload value");
        
        // Run 2 more cycles - should stay at zero
        run_timer_cycles(2);
        
        // Check still zero
        check_timer_value(8'h00, "countdown_to_zero_no_reload after zero");
        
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
        run_timer_cycles(3);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_with_reload interrupt not asserted at zero");
        end
        
        // Run 1 more cycle - should reload
        @(negedge i_clk);
        
        // Check value reloaded
        check_timer_value(8'h03, "countdown_with_reload value");
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_with_reload interrupt not cleared after reload");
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
        run_timer_cycles(1);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero interrupt not asserted");
        end
        
        // Deassert i_ce
        i_ce = 0;
        @(negedge i_clk);
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_ce_deasserted_at_zero interrupt not cleared by i_ce deassert");
        end
        
        // Check value still zero
        check_timer_value(8'h00, "countdown_ce_deasserted_at_zero value");
        
        // Reassert i_ce - should not count down from zero
        i_ce = 1;
        @(negedge i_clk);
        
        // Check value still zero
        check_timer_value(8'h00, "countdown_ce_deasserted_at_zero after reassert");
        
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
        run_timer_cycles(2);
        
        // Check value decremented correctly
        check_timer_value(8'hFD, "countdown_max_value");
        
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
        run_timer_cycles(1);
        
        // Check value is zero and interrupt asserted
        check_timer_value(8'h00, "countdown_value_one value");
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_value_one interrupt not asserted");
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
        run_timer_cycles(2);
        
        // Check value stays zero
        check_timer_value(8'h00, "countdown_value_zero");
        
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
        run_timer_cycles(2);
        
        // Write new value while running
        wb_write(8'h0A);
        
        // Check new value loaded
        check_timer_value(8'h0A, "countdown_consecutive_writes new value");
        
        expected_value = 8'h0A;
        expected_int = 0;
        
        // Run 2 more cycles
        run_timer_cycles(2);
        
        // Check value decremented from new value
        check_timer_value(8'h08, "countdown_consecutive_writes decrement");
        
        i_ce = 0;
        @(negedge i_clk);
    end
    
    // Final check
    initial begin
        wait(test_count == 10);
        #10;
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end
    
endmodule
