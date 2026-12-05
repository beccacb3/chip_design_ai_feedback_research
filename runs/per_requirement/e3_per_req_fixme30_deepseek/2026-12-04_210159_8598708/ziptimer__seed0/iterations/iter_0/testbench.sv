`timescale 1ns/1ps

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
        // Wait for ack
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

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_TIMER_COUNTDOWN u_REQ_TIMER_COUNTDOWN();
    tb_REQ_WB_STALL u_REQ_WB_STALL();

    initial begin
        wait (u_REQ_TIMER_COUNTDOWN.__req_done && u_REQ_WB_STALL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
