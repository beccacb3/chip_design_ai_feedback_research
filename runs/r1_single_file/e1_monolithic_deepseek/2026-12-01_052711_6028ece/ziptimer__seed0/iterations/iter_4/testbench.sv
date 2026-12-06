`timescale 1ns/1ps

module tb_ziptimer;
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
    
    // Expected values
    reg [BW-1:0] expected_value;
    reg expected_int;
    reg expected_running;
    reg [BW-1:0] expected_reload_value;
    reg expected_auto_reload;
    reg interrupt_pending;
    
    // Test control
    integer test_count = 0;
    reg [BW-1:0] read_data;
    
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
    
    // Task: Reset DUT
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            expected_value = 0;
            expected_int = 0;
            expected_running = 0;
            expected_reload_value = 0;
            expected_auto_reload = 0;
            interrupt_pending = 0;
            #1;
        end
    endtask
    
    // Task: Perform Wishbone write with proper handshake
    task wb_write;
        input [BW-1:0] data;
        integer timeout_count;
        begin
            // Set up write signals before clock edge
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for acknowledge with timeout
            timeout_count = 0;
            @(posedge i_clk);
            #1;
            while (!o_wb_ack && timeout_count < 10) begin
                @(posedge i_clk);
                #1;
                timeout_count = timeout_count + 1;
            end
            
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: Write acknowledge not received");
            end
            
            // Deassert signals after acknowledge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            #1;
        end
    endtask
    
    // Task: Perform Wishbone read with proper handshake
    task wb_read;
        output [BW-1:0] data;
        integer timeout_count;
        begin
            // Set up read signals before clock edge
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for acknowledge with timeout
            timeout_count = 0;
            @(posedge i_clk);
            #1;
            while (!o_wb_ack && timeout_count < 10) begin
                @(posedge i_clk);
                #1;
                timeout_count = timeout_count + 1;
            end
            
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: Read acknowledge not received");
            end
            
            data = o_wb_data;
            
            // Deassert signals after acknowledge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            #1;
        end
    endtask
    
    // Task: Check outputs
    task check_outputs;
        input [BW-1:0] expected_val;
        input expected_int_val;
        input string check_name;
        begin
            if (o_wb_data !== expected_val) begin
                $fatal(1, "FAIL: %s - o_wb_data = %0d, expected %0d", 
                       check_name, o_wb_data, expected_val);
            end
            if (o_int !== expected_int_val) begin
                $fatal(1, "FAIL: %s - o_int = %0d, expected %0d", 
                       check_name, o_int, expected_int_val);
            end
            if (o_wb_stall !== 0) begin
                $fatal(1, "FAIL: %s - o_wb_stall should be 0", check_name);
            end
        end
    endtask
    
    // Task: Run timer for N cycles with CE control
    task run_cycles;
        input integer cycles;
        input integer ce_value;
        integer i;
        begin
            i_ce = ce_value;
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge i_clk);
                #1;
                // Update expected value after DUT settles
                if (expected_running && ce_value) begin
                    if (expected_value > 0) begin
                        expected_value = expected_value - 1;
                        if (expected_value == 0) begin
                            interrupt_pending = 1;
                            if (expected_auto_reload) begin
                                expected_value = expected_reload_value;
                                expected_running = 1;
                            end else begin
                                expected_running = 0;
                            end
                        end
                    end
                end
                // Check interrupt after expected update
                if (o_int !== expected_int) begin
                    $fatal(1, "FAIL: Interrupt mismatch at cycle %0d - got %0d, expected %0d", 
                           i, o_int, expected_int);
                end
            end
        end
    endtask
    
    // Task: Wait for interrupt assertion
    task wait_for_interrupt;
        integer timeout_count;
        begin
            timeout_count = 0;
            while (o_int !== 1 && timeout_count < 10) begin
                @(posedge i_clk);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (o_int !== 1) begin
                $fatal(1, "FAIL: Interrupt not asserted within timeout");
            end
            expected_int = 1;
        end
    endtask
    
    // Test 1: Reset state
    initial begin
        reset_dut;
        #1;
        check_outputs(0, 0, "Reset state");
        test_count = test_count + 1;
        $display("Test 1 PASSED: Reset state");
    end
    
    // Test 2: Write initial value and start timer
    initial begin
        #20;
        reset_dut;
        // Write value 5 with auto-reload disabled (MSB=0)
        wb_write(32'h00000005);
        expected_value = 5;
        expected_reload_value = 5;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        #1;
        check_outputs(5, 0, "After write value 5");
        test_count = test_count + 1;
        $display("Test 2 PASSED: Write initial value");
    end
    
    // Test 3: Countdown to zero (one-shot)
    initial begin
        #40;
        reset_dut;
        wb_write(32'h00000003);
        expected_value = 3;
        expected_reload_value = 3;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        // Run 3 cycles: value goes 3->2->1->0
        run_cycles(3, 1);
        // Wait for interrupt to be asserted (next clock edge)
        wait_for_interrupt;
        #1;
        if (o_int !== 1) begin
            $fatal(1, "FAIL: Interrupt not asserted after countdown to zero");
        end
        if (o_wb_data !== 0) begin
            $fatal(1, "FAIL: Timer value should be 0 after countdown, got %0d", o_wb_data);
        end
        test_count = test_count + 1;
        $display("Test 3 PASSED: One-shot countdown to zero");
    end
    
    // Test 4: Auto-reload mode
    initial begin
        #80;
        reset_dut;
        // Write value 2 with auto-reload enabled (MSB=1)
        wb_write(32'h80000002);
        expected_value = 2;
        expected_reload_value = 2;
        expected_auto_reload = 1;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        // Run 2 cycles: value goes 2->1->0, then reloads to 2
        run_cycles(2, 1);
        // Wait for interrupt to be asserted
        wait_for_interrupt;
        #1;
        if (o_int !== 1) begin
            $fatal(1, "FAIL: Interrupt not asserted in auto-reload mode");
        end
        if (o_wb_data !== 2) begin
            $fatal(1, "FAIL: Timer should reload to 2, got %0d", o_wb_data);
        end
        test_count = test_count + 1;
        $display("Test 4 PASSED: Auto-reload mode");
    end
    
    // Test 5: Clock enable stops counting
    initial begin
        #120;
        reset_dut;
        wb_write(32'h00000005);
        expected_value = 5;
        expected_reload_value = 5;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        // Run 2 cycles with CE=1
        run_cycles(2, 1);
        // Now disable CE and run 3 cycles
        run_cycles(3, 0);
        // Value should still be 3
        #1;
        if (o_wb_data !== 3) begin
            $fatal(1, "FAIL: Timer should not count when CE=0, got %0d", o_wb_data);
        end
        test_count = test_count + 1;
        $display("Test 5 PASSED: Clock enable stops counting");
    end
    
    // Test 6: Read operation
    initial begin
        #160;
        reset_dut;
        wb_write(32'h0000000A);
        expected_value = 10;
        expected_reload_value = 10;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        // Run 3 cycles
        run_cycles(3, 1);
        
        // Read current value
        wb_read(read_data);
        if (read_data !== 7) begin
            $fatal(1, "FAIL: Read value = %0d, expected 7", read_data);
        end
        test_count = test_count + 1;
        $display("Test 6 PASSED: Read operation");
    end
    
    // Test 7: Interrupt cleared by write
    initial begin
        #200;
        reset_dut;
        wb_write(32'h00000001);
        expected_value = 1;
        expected_reload_value = 1;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        run_cycles(1, 1);
        wait_for_interrupt;
        #1;
        // Interrupt should be asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: Interrupt not asserted");
        end
        
        // Write new value to clear interrupt
        wb_write(32'h00000002);
        expected_value = 2;
        expected_reload_value = 2;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        #1;
        if (o_int !== 0) begin
            $fatal(1, "FAIL: Interrupt not cleared by write");
        end
        test_count = test_count + 1;
        $display("Test 7 PASSED: Interrupt cleared by write");
    end
    
    // Test 8: Interrupt cleared by CE deassertion
    initial begin
        #240;
        reset_dut;
        wb_write(32'h00000001);
        expected_value = 1;
        expected_reload_value = 1;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        run_cycles(1, 1);
        wait_for_interrupt;
        #1;
        // Interrupt should be asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: Interrupt not asserted");
        end
        
        // Deassert CE
        i_ce = 0;
        @(posedge i_clk);
        #1;
        if (o_int !== 0) begin
            $fatal(1, "FAIL: Interrupt not cleared by CE deassertion");
        end
        expected_int = 0;
        test_count = test_count + 1;
        $display("Test 8 PASSED: Interrupt cleared by CE deassertion");
    end
    
    // Test 9: Non-reloadable mode (if RELOADABLE=0)
    initial begin
        #280;
        if (RELOADABLE == 0) begin
            reset_dut;
            wb_write(32'h00000002);
            expected_value = 2;
            expected_reload_value = 2;
            expected_auto_reload = 0;
            expected_running = 1;
            expected_int = 0;
            interrupt_pending = 0;
            
            run_cycles(2, 1);
            wait_for_interrupt;
            #1;
            if (o_int !== 1) begin
                $fatal(1, "FAIL: Interrupt not asserted in non-reloadable mode");
            end
            if (o_wb_data !== 0) begin
                $fatal(1, "FAIL: Timer should be 0 in non-reloadable mode");
            end
            test_count = test_count + 1;
            $display("Test 9 PASSED: Non-reloadable mode");
        end else begin
            $display("Test 9 SKIPPED: RELOADABLE=1");
        end
    end
    
    // Test 10: Maximum value countdown
    initial begin
        #320;
        reset_dut;
        wb_write(32'hFFFFFFFF);
        expected_value = 32'hFFFFFFFF;
        expected_reload_value = 32'hFFFFFFFF;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        run_cycles(1, 1);
        #1;
        if (o_wb_data !== 32'hFFFFFFFE) begin
            $fatal(1, "FAIL: Max value countdown - got %0h, expected %0h", 
                   o_wb_data, 32'hFFFFFFFE);
        end
        test_count = test_count + 1;
        $display("Test 10 PASSED: Maximum value countdown");
    end
    
    // Test 11: Write while running
    initial begin
        #360;
        reset_dut;
        wb_write(32'h0000000A);
        expected_value = 10;
        expected_reload_value = 10;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        
        run_cycles(2, 1);
        // Write new value while running
        wb_write(32'h00000005);
        expected_value = 5;
        expected_reload_value = 5;
        expected_auto_reload = 0;
        expected_running = 1;
        expected_int = 0;
        interrupt_pending = 0;
        #1;
        if (o_wb_data !== 5) begin
            $fatal(1, "FAIL: Write while running - got %0d, expected 5", o_wb_data);
        end
        test_count = test_count + 1;
        $display("Test 11 PASSED: Write while running");
    end
    
    // Test 12: Stall signal always 0
    initial begin
        #400;
        reset_dut;
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL: Stall signal should always be 0");
        end
        test_count = test_count + 1;
        $display("Test 12 PASSED: Stall signal always 0");
    end
    
    // Final summary
    initial begin
        #440;
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
