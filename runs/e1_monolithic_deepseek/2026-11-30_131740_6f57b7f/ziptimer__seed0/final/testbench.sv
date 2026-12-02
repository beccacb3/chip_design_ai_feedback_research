`timescale 1ns/1ps

module tb_ziptimer;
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
    
    // Testbench variables
    logic [BW-1:0] expected_value;
    logic expected_int;
    logic [BW-1:0] read_data;
    int cycle_count;
    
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
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: Write acknowledge not received");
            end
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
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: Read acknowledge not received");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check interrupt behavior
    task check_interrupt(input logic expected);
        begin
            if (o_int !== expected) begin
                $fatal(1, "FAIL: Interrupt mismatch. Expected %0d, got %0d", expected, o_int);
            end
        end
    endtask
    
    // Task to check timer value via read (accounts for read cycles)
    task check_value(input logic [BW-1:0] expected);
        begin
            wb_read(read_data);
            if (read_data !== expected) begin
                $fatal(1, "FAIL: Timer value mismatch. Expected %0d, got %0d", expected, read_data);
            end
        end
    endtask
    
    // Task to run clock cycles
    task run_cycles(input int cycles);
        begin
            repeat (cycles) @(posedge i_clk);
        end
    endtask
    
    // Reset task
    task reset_dut();
        begin
            i_rst = 1;
            i_ce = 0;
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
            // Check reset state
            if (o_int !== 0) begin
                $fatal(1, "FAIL: Interrupt not cleared after reset");
            end
            if (o_wb_stall !== 0) begin
                $fatal(1, "FAIL: Stall should be 0");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test 1: Basic countdown without reload
        $display("Test 1: Basic countdown");
        i_ce = 1;
        wb_write(8'h05);  // Start timer with value 5
        expected_value = 5;
        expected_int = 0;
        
        // Check initial value (timer should be 5 after write, but read takes 2 cycles)
        // After write, timer is 5. Read takes 2 cycles, so timer decrements to 3
        check_value(3);
        check_interrupt(expected_int);
        
        // Run 3 more cycles to reach zero (total 5 from initial write)
        run_cycles(3);
        check_interrupt(1);
        
        // Check timer stops at zero
        check_value(0);
        
        // Test 2: Timer stops after reaching zero (no reload)
        $display("Test 2: Timer stops at zero");
        run_cycles(3);
        check_interrupt(1);  // Interrupt should remain asserted
        check_value(0);
        
        // Test 3: Write while running resets timer
        $display("Test 3: Write while running");
        wb_write(8'h03);
        expected_value = 3;
        // After write, timer is 3. Read takes 2 cycles, so timer decrements to 1
        check_value(1);
        check_interrupt(0);  // Interrupt should be cleared by write
        
        // Test 4: Countdown with clock enable
        $display("Test 4: Clock enable behavior");
        i_ce = 0;
        run_cycles(2);
        check_value(1);  // Should not decrement (CE=0)
        i_ce = 1;
        run_cycles(1);
        check_value(0);  // Decrements to 0
        
        // Test 5: Auto-reload functionality
        $display("Test 5: Auto-reload");
        wb_write(8'h84);  // Set auto-reload with value 4
        expected_value = 4;
        // After write, timer is 4. Read takes 2 cycles, so timer decrements to 2
        check_value(2);
        
        // Run 2 more cycles to reach zero (total 4 from initial write)
        run_cycles(2);
        check_interrupt(1);
        
        // Should reload to 4
        run_cycles(1);
        check_value(4);
        check_interrupt(0);  // Interrupt should be cleared after reload
        
        // Test 6: Multiple reloads
        $display("Test 6: Multiple reloads");
        run_cycles(4);
        check_interrupt(1);
        run_cycles(1);
        check_value(4);
        check_interrupt(0);
        
        // Test 7: Disable auto-reload
        $display("Test 7: Disable auto-reload");
        wb_write(8'h02);  // Write without auto-reload flag
        expected_value = 2;
        // After write, timer is 2. Read takes 2 cycles, so timer decrements to 0
        check_value(0);
        
        run_cycles(2);
        check_interrupt(1);
        run_cycles(2);
        check_value(0);  // Should stay at zero
        check_interrupt(1);
        
        // Test 8: Reset clears everything
        $display("Test 8: Reset behavior");
        reset_dut();
        check_value(0);
        check_interrupt(0);
        
        // Test 9: Maximum value countdown
        $display("Test 9: Maximum value");
        i_ce = 1;
        wb_write(8'hFF);
        expected_value = 8'hFF;
        // After write, timer is 255. Read takes 2 cycles, so timer decrements to 253
        check_value(8'hFD);
        
        // Test 10: Write with auto-reload flag but RELOADABLE=1
        $display("Test 10: Auto-reload flag with value");
        wb_write(8'hA5);  // Auto-reload enabled, value 0x25
        expected_value = 8'h25;
        // After write, timer is 37. Read takes 2 cycles, so timer decrements to 35
        check_value(8'h23);
        
        // Test 11: Stall signal always 0
        $display("Test 11: Stall signal");
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: Stall signal should always be 0");
        end
        
        // Test 12: Interrupt cleared by write
        $display("Test 12: Interrupt cleared by write");
        wb_write(8'h01);
        run_cycles(1);
        check_interrupt(1);
        wb_write(8'h02);
        check_interrupt(0);
        
        // Test 13: Countdown with CE deasserted at zero
        $display("Test 13: CE deasserted at zero");
        wb_write(8'h01);
        run_cycles(1);
        check_interrupt(1);
        i_ce = 0;
        run_cycles(2);
        check_interrupt(0);  // Interrupt should be cleared when CE is deasserted
        
        // Test 14: Read during countdown
        $display("Test 14: Read during countdown");
        i_ce = 1;
        wb_write(8'h05);
        run_cycles(2);
        check_value(1);  // After 2 cycles from write, timer is 3, read takes 2 more cycles -> 1
        
        // Test 15: Back-to-back writes
        $display("Test 15: Back-to-back writes");
        wb_write(8'h03);
        wb_write(8'h07);
        // After second write, timer is 7. Read takes 2 cycles, so timer decrements to 5
        check_value(5);
        
        // Test 16: Write with CE deasserted
        $display("Test 16: Write with CE deasserted");
        i_ce = 0;
        wb_write(8'h0A);
        check_value(10);  // CE=0, so no decrement during read
        run_cycles(2);
        check_value(10);  // Should not change
        
        // Test 17: Interrupt behavior with auto-reload and CE
        $display("Test 17: Auto-reload with CE");
        i_ce = 1;
        wb_write(8'h82);  // Auto-reload with value 2
        run_cycles(2);
        check_interrupt(1);
        i_ce = 0;
        run_cycles(1);
        check_interrupt(0);  // CE deasserted clears interrupt
        i_ce = 1;
        run_cycles(1);
        check_value(2);  // Should have reloaded
        
        // Test 18: Zero value write
        $display("Test 18: Zero value write");
        wb_write(8'h00);
        check_value(0);
        run_cycles(1);
        check_interrupt(1);  // Should immediately interrupt
        
        // Test 19: Verify stall during operations
        $display("Test 19: Stall during operations");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 8'h05;
        @(posedge i_clk);
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: Stall should be 0 during write");
        end
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        
        // Test 20: Long countdown
        $display("Test 20: Long countdown");
        wb_write(8'h10);
        run_cycles(16);
        check_interrupt(1);
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
