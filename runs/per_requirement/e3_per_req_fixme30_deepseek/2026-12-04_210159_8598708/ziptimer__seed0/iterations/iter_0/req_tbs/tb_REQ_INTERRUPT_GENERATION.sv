`timescale 1ns/1ps

module tb_REQ_INTERRUPT_GENERATION;
    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk, i_rst, i_ce;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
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
    
    // Task: Initialize bus signals
    task init_bus();
        begin
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            // Wait for ack
            while (!o_wb_ack) @(posedge i_clk);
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
            while (!o_wb_ack) @(posedge i_clk);
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for N clock cycles
    task wait_cycles(input integer n);
        begin
            repeat (n) @(posedge i_clk);
        end
    endtask
    
    // Task: Check interrupt assertion
    task check_int_asserted(input string scenario);
        begin
            if (o_int !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s: Interrupt not asserted when expected", scenario);
            end
        end
    endtask
    
    // Task: Check interrupt deasserted
    task check_int_deasserted(input string scenario);
        begin
            if (o_int !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s: Interrupt not cleared when expected", scenario);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        init_bus();
        
        // Reset the DUT
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: interrupt_asserted
        $display("Test: interrupt_asserted");
        // Configure timer with reload disabled (MSB=0) and value=3
        wb_write(32'h00000003);
        // Start timer
        wb_write(32'h80000003); // MSB=1 to start, value=3
        
        // Enable clock enable
        i_ce = 1;
        
        // Wait for timer to count down to zero (3 cycles)
        wait_cycles(3);
        
        // Check interrupt asserted
        check_int_asserted("interrupt_asserted");
        
        // Test 2: interrupt_cleared_reset
        $display("Test: interrupt_cleared_reset");
        // Assert reset
        i_rst = 1;
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Check interrupt cleared
        check_int_deasserted("interrupt_cleared_reset");
        
        // Release reset
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 3: interrupt_cleared_no_ce
        $display("Test: interrupt_cleared_no_ce");
        // Configure timer with reload disabled and value=2
        wb_write(32'h00000002);
        // Start timer
        wb_write(32'h80000002);
        
        // Enable clock enable
        i_ce = 1;
        
        // Wait for timer to count down to zero (2 cycles)
        wait_cycles(2);
        
        // Check interrupt asserted
        check_int_asserted("interrupt_cleared_no_ce setup");
        
        // Disable clock enable
        i_ce = 0;
        @(negedge i_clk);
        
        // Check interrupt cleared
        check_int_deasserted("interrupt_cleared_no_ce");
        
        // Additional check: interrupt should not be cleared by write
        $display("Test: interrupt not cleared by write");
        // Re-enable clock enable and let timer run to zero again
        i_ce = 1;
        wb_write(32'h00000001); // Write new value (should not clear interrupt)
        wait_cycles(1);
        
        // Check interrupt asserted (should still be asserted from previous countdown)
        check_int_asserted("interrupt_not_cleared_by_write");
        
        // Clean up
        i_ce = 0;
        i_rst = 1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Testbench timeout");
    end

endmodule
