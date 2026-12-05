module tb_REQ_RUNNING_CONTROL;
    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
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
        #1;
        i_rst = 0;
        @(negedge i_clk);
        #1;
    endtask
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        // Set signals before rising edge
        @(negedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        
        // Wait for ack
        @(posedge i_clk);
        #1;
        wait(o_wb_ack == 1);
        
        // Deassert signals
        @(negedge i_clk);
        #1;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        // Set signals before rising edge
        @(negedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        
        // Wait for ack
        @(posedge i_clk);
        #1;
        wait(o_wb_ack == 1);
        data = o_wb_data;
        
        // Deassert signals
        @(negedge i_clk);
        #1;
        i_wb_cyc = 0;
        i_wb_stb = 0;
    endtask
    
    // Task: Advance clock cycles
    task advance_cycles(input integer cycles);
        repeat(cycles) @(posedge i_clk);
        #1;
    endtask
    
    // Test: start_with_nonzero
    task test_start_with_nonzero();
        logic [BW-1:0] read_data;
        $display("  [TEST] start_with_nonzero");
        
        reset_dut();
        i_ce = 1;
        
        // Write non-zero value (e.g., 5)
        wb_write(32'h00000005);
        
        // Check timer is running by reading value after 1 cycle
        // Note: write completes on posedge, so 1 more cycle gives value 4
        advance_cycles(1);
        wb_read(read_data);
        if (read_data != 32'h00000004) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not start counting down after non-zero write. Expected 4, got %0h", read_data);
        end
        
        // Verify interrupt not asserted yet
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt asserted prematurely");
        end
    endtask
    
    // Test: start_with_zero
    task test_start_with_zero();
        logic [BW-1:0] read_data;
        $display("  [TEST] start_with_zero");
        
        reset_dut();
        i_ce = 1;
        
        // Write zero value
        wb_write(32'h00000000);
        
        // Check timer is not running by reading value after 2 cycles
        advance_cycles(2);
        wb_read(read_data);
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should not start with zero write. Expected 0, got %0h", read_data);
        end
        
        // Verify interrupt not asserted
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt asserted with zero write");
        end
    endtask
    
    // Test: stop_on_zero_no_reload
    task test_stop_on_zero_no_reload();
        logic [BW-1:0] read_data;
        $display("  [TEST] stop_on_zero_no_reload");
        
        reset_dut();
        i_ce = 1;
        
        // Write value 2 with auto-reload disabled (MSB = 0)
        wb_write(32'h00000002);
        
        // Advance 2 cycles to reach zero (write cycle decrements to 1, then 1 more to 0)
        advance_cycles(1);
        
        // Check interrupt asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when timer reaches zero");
        end
        
        // Advance more cycles and check timer stopped (value stays at 0)
        advance_cycles(3);
        wb_read(read_data);
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should stop at zero without reload. Expected 0, got %0h", read_data);
        end
        
        // Check interrupt remains asserted
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt should remain asserted after stopping");
        end
    endtask
    
    // Test: reset_asserted
    task test_reset_asserted();
        logic [BW-1:0] read_data;
        $display("  [TEST] reset_asserted");
        
        reset_dut();
        i_ce = 1;
        
        // Start timer with non-zero value
        wb_write(32'h0000000A);
        
        // Advance 2 cycles
        advance_cycles(2);
        
        // Assert reset
        i_rst = 1;
        @(negedge i_clk);
        #1;
        
        // Check timer stopped and value reset
        wb_read(read_data);
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value not reset after reset. Expected 0, got %0h", read_data);
        end
        
        // Check interrupt cleared
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not cleared after reset");
        end
        
        // Deassert reset
        i_rst = 0;
        @(negedge i_clk);
        #1;
        
        // Verify timer doesn't run after reset
        advance_cycles(3);
        wb_read(read_data);
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should not run after reset. Expected 0, got %0h", read_data);
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RUNNING_CONTROL tests...");
        
        // Run all tests
        test_start_with_nonzero();
        $display("  PASS: start_with_nonzero");
        
        test_start_with_zero();
        $display("  PASS: start_with_zero");
        
        test_stop_on_zero_no_reload();
        $display("  PASS: stop_on_zero_no_reload");
        
        test_reset_asserted();
        $display("  PASS: reset_asserted");
        
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Testbench timeout");
    end

endmodule
