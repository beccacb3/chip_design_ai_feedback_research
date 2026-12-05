module tb_REQ_TIMER_RELOAD;
    // Parameters matching DUT defaults
    parameter BW = 32;
    parameter RELOADABLE = 1;
    
    // Testbench signals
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
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            // Wait for ack
            wait(o_wb_ack == 1);
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            wait(o_wb_ack == 1);
            data = o_wb_data;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Wait for interrupt
    task wait_for_interrupt;
        begin
            wait(o_int == 1);
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Run timer for N cycles
    task run_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge i_clk);
                #1;
            end
        end
    endtask
    
    // Test scenario: reload_on_zero
    task test_reload_on_zero;
        reg [BW-1:0] read_data;
        integer i;
        begin
            $display("Testing reload_on_zero scenario...");
            
            // Reset DUT
            i_rst = 1;
            run_cycles(2);
            i_rst = 0;
            run_cycles(2);
            
            // Check initial state
            if (o_int !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be 0 after reset");
            if (o_wb_stall !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Stall should be 0");
            
            // Configure timer with reload enabled (MSB=1) and reload value
            // Write value: MSB=1 (auto_reload), bits[BW-2:0] = reload value
            i_wb_data = {1'b1, {(BW-1){1'b0}}}; // reload value = 0, auto_reload = 1
            wb_write(i_wb_data);
            
            // Write initial count value (e.g., 3)
            i_wb_data = 3;
            wb_write(i_wb_data);
            
            // Enable counting
            i_ce = 1;
            
            // Run for 3 cycles to reach zero
            run_cycles(3);
            
            // Check interrupt asserted
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted after countdown");
            
            // Check timer value reloaded to 0 (reload value)
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 0, got %0d", read_data);
            
            // Run 1 more cycle to verify counting continues from reload value
            run_cycles(1);
            
            // Check interrupt cleared and timer decremented
            if (o_int !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be cleared after reload");
            
            // Read timer value (should be 0 since reload value was 0 and it decremented)
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer value mismatch after reload, got %0d", read_data);
            
            // Test with non-zero reload value
            // Write reload value = 2 with auto_reload enabled
            i_wb_data = {1'b1, 2'd2, {(BW-3){1'b0}}};
            wb_write(i_wb_data);
            
            // Write initial count value = 1
            i_wb_data = 1;
            wb_write(i_wb_data);
            
            // Run 1 cycle to reach zero
            run_cycles(1);
            
            // Check interrupt asserted
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted for second test");
            
            // Check timer reloaded to 2
            wb_read(read_data);
            if (read_data !== 2) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 2, got %0d", read_data);
            
            // Run 2 cycles to reach zero again
            run_cycles(2);
            
            // Check interrupt asserted again
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted after second countdown");
            
            // Check timer reloaded to 2 again
            wb_read(read_data);
            if (read_data !== 2) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 2 again, got %0d", read_data);
            
            // Disable counting
            i_ce = 0;
            run_cycles(2);
            
            $display("reload_on_zero scenario passed");
        end
    endtask
    
    // Test scenario: no_reload_without_auto
    task test_no_reload_without_auto;
        reg [BW-1:0] read_data;
        begin
            $display("Testing no_reload_without_auto scenario...");
            
            // Reset DUT
            i_rst = 1;
            run_cycles(2);
            i_rst = 0;
            run_cycles(2);
            
            // Configure timer with reload disabled (MSB=0) and reload value
            // Write value: MSB=0 (no auto_reload), bits[BW-2:0] = reload value
            i_wb_data = {1'b0, 5'd5, {(BW-6){1'b0}}}; // reload value = 5, auto_reload = 0
            wb_write(i_wb_data);
            
            // Write initial count value = 2
            i_wb_data = 2;
            wb_write(i_wb_data);
            
            // Enable counting
            i_ce = 1;
            
            // Run 2 cycles to reach zero
            run_cycles(2);
            
            // Check interrupt asserted
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted without auto_reload");
            
            // Check timer value stays at 0 (no reload)
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should stay at 0 without auto_reload, got %0d", read_data);
            
            // Run more cycles to verify timer stays at 0
            run_cycles(3);
            
            // Check timer still at 0
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should remain at 0 without auto_reload, got %0d", read_data);
            
            // Check interrupt still asserted
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should remain asserted without auto_reload");
            
            // Disable counting
            i_ce = 0;
            run_cycles(2);
            
            $display("no_reload_without_auto scenario passed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for reset to settle
        run_cycles(2);
        
        // Run test scenarios
        test_reload_on_zero;
        test_no_reload_without_auto;
        
        // All tests passed
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test timeout");
    end
    
endmodule
