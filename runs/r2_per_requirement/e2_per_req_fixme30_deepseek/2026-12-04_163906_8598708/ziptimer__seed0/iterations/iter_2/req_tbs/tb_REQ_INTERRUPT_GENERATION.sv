`timescale 1ns/1ps

module tb_REQ_INTERRUPT_GENERATION;
    parameter BW = 32;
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
    reg [BW-1:0] expected_value;
    reg expected_int;
    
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
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Wishbone write not acknowledged");
            end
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
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Wishbone read not acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for N clock cycles with CE asserted
    // This task waits for the positive edge and then samples
    // immediately after the edge to capture the decremented value
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge i_clk);
                #1; // Small delay to allow DUT to settle after edge
            end
        end
    endtask
    
    // Task: Check interrupt state
    task check_interrupt(input expected, input string scenario);
        begin
            if (o_int !== expected) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Expected interrupt=%0d, got=%0d", 
                       scenario, expected, o_int);
            end
        end
    endtask
    
    // Task: Check timer value (mask off auto-reload bit)
    task check_value(input [BW-1:0] expected, input string scenario);
        reg [BW-1:0] actual_value;
        begin
            actual_value = o_wb_data & ((1 << (BW-1)) - 1);
            if (actual_value !== expected) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Expected value=%0d, got=%0d", 
                       scenario, expected, actual_value);
            end
        end
    endtask
    
    // Test 1: interrupt_asserted - Timer reaches zero and generates interrupt
    task test_interrupt_asserted;
        reg [BW-1:0] read_data;
        begin
            $display("  Testing interrupt_asserted scenario...");
            
            // Reset the timer
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Check reset state
            check_interrupt(0, "After reset");
            
            // Configure timer with reload disabled (MSB=0) and count value of 3
            wb_write(32'h00000003);
            
            // Start timer by writing with running bit (bit[BW-1]=1) 
            // and count value 3
            wb_write(32'h80000003);
            
            // Check interrupt is not yet asserted
            check_interrupt(0, "After starting timer");
            
            // Read current value (should be 3, masking off auto-reload bit)
            wb_read(read_data);
            check_value(32'h00000003, "Initial value");
            
            // Enable clock and wait for countdown
            i_ce = 1;
            
            // Cycle 1: value 3->2
            wait_cycles(1);
            wb_read(read_data);
            check_value(32'h00000002, "After 1 cycle");
            check_interrupt(0, "After 1 cycle");
            
            // Cycle 2: value 2->1
            wait_cycles(1);
            wb_read(read_data);
            check_value(32'h00000001, "After 2 cycles");
            check_interrupt(0, "After 2 cycles");
            
            // Cycle 3: value 1->0, interrupt should assert
            wait_cycles(1);
            check_interrupt(1, "After reaching zero");
            
            // Read value should be 0
            wb_read(read_data);
            check_value(32'h00000000, "Value at zero");
            
            // Verify interrupt remains asserted (not cleared by read)
            check_interrupt(1, "Interrupt persists after read");
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: interrupt_cleared_reset - Reset clears interrupt
    task test_interrupt_cleared_reset;
        begin
            $display("  Testing interrupt_cleared_reset scenario...");
            
            // Ensure interrupt is asserted from previous test
            check_interrupt(1, "Before reset");
            
            // Apply reset
            i_rst = 1;
            @(negedge i_clk);
            #1;
            check_interrupt(0, "After reset");
            
            // Release reset
            i_rst = 0;
            @(negedge i_clk);
            #1;
            check_interrupt(0, "After reset release");
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: interrupt_cleared_no_ce - Disabling clock enable clears interrupt
    task test_interrupt_cleared_no_ce;
        reg [BW-1:0] read_data;
        begin
            $display("  Testing interrupt_cleared_no_ce scenario...");
            
            // Configure timer with count value of 1
            wb_write(32'h00000001);
            
            // Start timer
            wb_write(32'h80000001);
            
            // Enable clock and wait for countdown to zero
            i_ce = 1;
            wait_cycles(1);  // value 1->0
            check_interrupt(1, "Interrupt asserted");
            
            // Disable clock enable
            i_ce = 0;
            @(negedge i_clk);
            #1;
            check_interrupt(0, "Interrupt cleared by disabling CE");
            
            // Verify interrupt stays cleared
            @(negedge i_clk);
            #1;
            check_interrupt(0, "Interrupt remains cleared");
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INTERRUPT_GENERATION tests...");
        
        // Wait for reset to settle
        #20;
        i_rst = 0;
        #10;
        
        // Run tests
        test_interrupt_asserted();
        test_interrupt_cleared_reset();
        test_interrupt_cleared_no_ce();
        
        // All tests passed
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Testbench timeout");
    end
    
endmodule
