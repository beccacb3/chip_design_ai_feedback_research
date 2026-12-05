`timescale 1ns/1ps

module tb_REQ_INTERRUPT_GENERATION;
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
    integer error_count = 0;
    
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
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Interrupt not asserted when expected", test_name);
            end
        end
    endtask
    
    // Task: Check interrupt cleared
    task check_interrupt_cleared(input string test_name);
        begin
            if (o_int) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Interrupt not cleared when expected", test_name);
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
    
    // Test 1: Interrupt asserted when timer reaches zero
    task test_interrupt_asserted;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_asserted");
            reset_dut();
            
            // Configure timer with small value (3) and start it
            // Write value 3 (no auto-reload, MSB=0)
            wb_write(32'h00000003);
            
            // Start timer by writing with running bit (bit 31 = 1 for start)
            // For this test, we'll use a write that starts the timer
            // The spec says write operations control running state
            // We'll write 0x80000003 to start with value 3
            wb_write(32'h80000003);
            
            // Enable clock
            i_ce = 1;
            
            // Wait for interrupt (should occur after 3 clock cycles)
            wait_for_interrupt(10);
            
            // Check interrupt is asserted
            check_interrupt_asserted("interrupt_asserted");
            
            // Verify timer value is 0
            wb_read(read_data);
            if (read_data[BW-1:0] != 0) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted - Timer value not 0 after reaching terminal count");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Interrupt cleared by reset
    task test_interrupt_cleared_reset;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_cleared_reset");
            reset_dut();
            
            // Configure and start timer
            wb_write(32'h00000002);
            wb_write(32'h80000002);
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
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_cleared_no_ce");
            reset_dut();
            
            // Configure and start timer
            wb_write(32'h00000002);
            wb_write(32'h80000002);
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
    
    // Test 4: Interrupt not cleared by Wishbone write (spec requirement)
    task test_interrupt_not_cleared_by_write;
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_not_cleared_by_write");
            reset_dut();
            
            // Configure and start timer
            wb_write(32'h00000002);
            wb_write(32'h80000002);
            i_ce = 1;
            
            // Wait for interrupt
            wait_for_interrupt(10);
            check_interrupt_asserted("interrupt_not_cleared_by_write");
            
            // Perform a write operation (should not clear interrupt)
            wb_write(32'h00000005);
            
            // Check interrupt is still asserted
            check_interrupt_asserted("interrupt_not_cleared_by_write");
            
            // Clean up
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Interrupt with auto-reload (periodic interrupts)
    task test_interrupt_auto_reload;
        reg [BW-1:0] read_data;
        integer interrupt_count;
        begin
            $display("  Test: interrupt_auto_reload");
            reset_dut();
            
            // Configure with auto-reload enabled (MSB=1) and value 2
            wb_write(32'h80000002);
            
            // Start timer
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
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_auto_reload - Expected at least 3 interrupts, got %0d", interrupt_count);
            end
            
            i_ce = 0;
            @(negedge i_clk);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: No interrupt when timer not running
    task test_no_interrupt_when_stopped;
        reg [BW-1:0] read_data;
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
        reg [BW-1:0] read_data;
        begin
            $display("  Test: interrupt_ce_gating");
            reset_dut();
            
            // Configure and start timer
            wb_write(32'h00000003);
            wb_write(32'h80000003);
            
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
        test_interrupt_not_cleared_by_write;
        test_interrupt_auto_reload;
        test_no_interrupt_when_stopped;
        test_interrupt_ce_gating;
        
        // All tests passed
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Testbench timeout");
    end
    
endmodule
