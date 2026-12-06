`timescale 1ns/1ps

module tb_REQ_TIMER_COUNTDOWN;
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
    integer errors = 0;
    logic [BW-1:0] expected_value;
    logic expected_int;
    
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
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Write operation did not get acknowledged");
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
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Read operation did not get acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Wait for N clock cycles with clock enable
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge i_clk);
                #1;
            end
        end
    endtask
    
    // Task: Check timer value
    task check_value(input [BW-1:0] expected, input string context);
        logic [BW-1:0] read_value;
        begin
            wb_read(read_value);
            if (read_value !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Expected value %0d, got %0d", context, expected, read_value);
            end
        end
    endtask
    
    // Task: Check interrupt state
    task check_int(input logic expected, input string context);
        begin
            #1;
            if (o_int !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Expected interrupt %0d, got %0d", context, expected, o_int);
            end
        end
    endtask
    
    // Test 1: countdown_active - Timer decrements each cycle when running and CE asserted
    task test_countdown_active();
        logic [BW-1:0] read_value;
        begin
            $display("Testing countdown_active...");
            
            // Reset and initialize
            i_rst = 1;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(posedge i_clk);
            #1;
            
            // Start timer with value 5 (bit 7 = 1 to enable reload, value = 5)
            wb_write(8'h85); // 0x85 = 1000_0101, reload enabled, value = 5
            expected_value = 5;
            
            // Enable clock enable
            i_ce = 1;
            
            // Check initial value
            check_value(5, "Initial value after write");
            
            // Wait 1 cycle and check decrement
            wait_cycles(1);
            expected_value = 4;
            check_value(4, "After 1 cycle");
            
            // Wait 2 more cycles
            wait_cycles(2);
            expected_value = 2;
            check_value(2, "After 3 total cycles");
            
            // Wait until timer reaches 0
            wait_cycles(2);
            expected_value = 0;
            check_value(0, "Timer reached zero");
            
            // Check interrupt asserted
            check_int(1, "Interrupt after reaching zero");
            
            // Disable CE
            i_ce = 0;
            #1;
            check_int(0, "Interrupt cleared when CE deasserted");
            
            $display("countdown_active test passed");
        end
    endtask
    
    // Test 2: countdown_paused - Timer does not decrement when CE is deasserted
    task test_countdown_paused();
        logic [BW-1:0] read_value;
        begin
            $display("Testing countdown_paused...");
            
            // Reset
            i_rst = 1;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(posedge i_clk);
            #1;
            
            // Start timer with value 5, reload disabled (bit 7 = 0)
            wb_write(8'h05); // value = 5, no reload
            expected_value = 5;
            
            // Enable CE
            i_ce = 1;
            
            // Wait 1 cycle
            wait_cycles(1);
            expected_value = 4;
            check_value(4, "After 1 cycle with CE");
            
            // Disable CE
            i_ce = 0;
            
            // Wait 3 cycles with CE deasserted
            wait_cycles(3);
            check_value(4, "Value unchanged after 3 cycles without CE");
            
            // Re-enable CE
            i_ce = 1;
            
            // Wait 1 cycle
            wait_cycles(1);
            expected_value = 3;
            check_value(3, "Decrement resumes after CE re-enabled");
            
            // Disable CE and reset
            i_ce = 0;
            i_rst = 1;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            
            $display("countdown_paused test passed");
        end
    endtask
    
    // Test 3: countdown_suspended_on_int - Timer stops at zero when interrupt is pending
    task test_countdown_suspended_on_int();
        logic [BW-1:0] read_value;
        begin
            $display("Testing countdown_suspended_on_int...");
            
            // Reset
            i_rst = 1;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(posedge i_clk);
            #1;
            
            // Start timer with value 2, reload disabled
            wb_write(8'h02); // value = 2, no reload
            expected_value = 2;
            
            // Enable CE
            i_ce = 1;
            
            // Wait 1 cycle
            wait_cycles(1);
            expected_value = 1;
            check_value(1, "After 1 cycle");
            
            // Wait 1 more cycle to reach zero
            wait_cycles(1);
            expected_value = 0;
            check_value(0, "Timer reached zero");
            
            // Check interrupt asserted
            check_int(1, "Interrupt asserted at zero");
            
            // Wait 3 more cycles with CE asserted - value should stay at 0
            wait_cycles(3);
            check_value(0, "Value stays at zero while interrupt pending");
            
            // Check interrupt still asserted
            check_int(1, "Interrupt remains asserted");
            
            // Write new value to clear interrupt and restart
            wb_write(8'h03); // value = 3, no reload
            expected_value = 3;
            
            // Check interrupt cleared
            check_int(0, "Interrupt cleared after new write");
            
            // Check new value loaded
            check_value(3, "New value loaded");
            
            // Wait 1 cycle
            wait_cycles(1);
            expected_value = 2;
            check_value(2, "Decrement resumes after interrupt cleared");
            
            // Cleanup
            i_ce = 0;
            i_rst = 1;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            
            $display("countdown_suspended_on_int test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for reset
        @(posedge i_clk);
        #1;
        i_rst = 0;
        @(posedge i_clk);
        #1;
        
        // Run tests
        test_countdown_active();
        test_countdown_paused();
        test_countdown_suspended_on_int();
        
        // All tests passed
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Testbench timeout");
    end
    
endmodule
