`timescale 1ns/1ps

module tb_REQ_RUNNING_CONTROL;
    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count;
    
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
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Write operation did not get acknowledged");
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
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Read operation did not get acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge i_clk);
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
    
    // Task: Wait for timer to reach zero with timeout
    task wait_for_zero(input integer max_cycles);
        integer i;
        reg [BW-1:0] read_data;
        reg found_zero;
        begin
            found_zero = 0;
            for (i = 0; i < max_cycles; i = i + 1) begin
                wait_cycles(1);
                wb_read(read_data);
                if (read_data == 0) begin
                    found_zero = 1;
                    i = max_cycles; // exit loop
                end
            end
            if (!found_zero) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reach zero within timeout");
            end
        end
    endtask
    
    // Test: start_with_nonzero
    task test_start_with_nonzero;
        reg [BW-1:0] read_data;
        begin
            $display("  [TEST] start_with_nonzero");
            reset_dut();
            
            // Write non-zero value to start timer
            wb_write(32'h00000010);
            
            // Enable counting
            i_ce = 1;
            
            // Wait a few cycles and check timer is counting
            wait_cycles(2);
            
            // Read current value - should be less than initial
            wb_read(read_data);
            if (read_data >= 32'h00000010) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not start counting after non-zero write");
            end
            
            // Check timer continues counting
            wait_cycles(2);
            wb_read(read_data);
            if (read_data >= 32'h0000000E) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not continue counting down");
            end
            
            i_ce = 0;
        end
    endtask
    
    // Test: start_with_zero
    task test_start_with_zero;
        reg [BW-1:0] read_data;
        begin
            $display("  [TEST] start_with_zero");
            reset_dut();
            
            // Write zero value - should not start timer
            wb_write(32'h00000000);
            
            // Enable counting
            i_ce = 1;
            
            // Wait a few cycles
            wait_cycles(4);
            
            // Read current value - should still be zero
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer started with zero initial value");
            end
            
            i_ce = 0;
        end
    endtask
    
    // Test: stop_on_zero_no_reload
    task test_stop_on_zero_no_reload;
        reg [BW-1:0] read_data;
        begin
            $display("  [TEST] stop_on_zero_no_reload");
            reset_dut();
            
            // Write small non-zero value with auto-reload disabled (MSB=0)
            wb_write(32'h00000003);
            
            // Enable counting
            i_ce = 1;
            
            // Wait for timer to reach zero (with timeout)
            wait_for_zero(20);
            
            // Check interrupt is asserted
            if (!o_int) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when timer reached zero");
            end
            
            // Read current value - should be zero
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value not zero after countdown");
            end
            
            // Wait more cycles - timer should stay at zero (not running)
            wait_cycles(4);
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer continued counting after reaching zero without reload");
            end
            
            i_ce = 0;
        end
    endtask
    
    // Test: reset_asserted
    task test_reset_asserted;
        reg [BW-1:0] read_data;
        begin
            $display("  [TEST] reset_asserted");
            reset_dut();
            
            // Start timer with non-zero value
            wb_write(32'h00000020);
            i_ce = 1;
            
            // Let it count for a few cycles
            wait_cycles(3);
            
            // Assert reset
            i_rst = 1;
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Check timer is stopped and value is zero
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value not zero after reset");
            end
            
            // Check interrupt is deasserted
            if (o_int) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not cleared after reset");
            end
            
            // Wait and verify timer doesn't count
            wait_cycles(4);
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer counting after reset");
            end
            
            i_ce = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        $display("Starting REQ_RUNNING_CONTROL tests...");
        
        test_start_with_nonzero();
        test_count = test_count + 1;
        
        test_start_with_zero();
        test_count = test_count + 1;
        
        test_stop_on_zero_no_reload();
        test_count = test_count + 1;
        
        test_reset_asserted();
        test_count = test_count + 1;
        
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Testbench timeout");
    end

endmodule
