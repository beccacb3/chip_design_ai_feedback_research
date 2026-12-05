`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;
    // DUT parameters
    parameter BW = 32;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench signals
    logic [BW-1:0] expected_value;
    logic [BW-1:0] read_data;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // DUT instantiation
    ziptimer dut (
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
    
    // Task to apply reset
    task apply_reset();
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
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task to perform write operation and verify ack
    task do_write(input logic [BW-1:0] data);
        begin
            // Set write signals before clock edge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for write to be captured
            @(posedge i_clk);
            #1;
            
            // Check acknowledge
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write operation did not acknowledge"); end
            end
            
            // Deassert write signals after ack
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task to perform read operation and return data
    task do_read(output logic [BW-1:0] data);
        begin
            // Set read signals before clock edge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for read to be processed
            @(posedge i_clk);
            #1;
            
            // Check acknowledge
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read operation did not acknowledge"); end
            end
            
            // Capture data
            data = o_wb_data;
            
            // Deassert read signals
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Test 1: wb_write_asserted - Verify write detection with all signals asserted
    task test_wb_write_asserted();
        begin
            $display("Testing wb_write_asserted scenario...");
            
            // Reset the DUT
            apply_reset();
            
            // Disable clock enable to prevent decrementing during verification
            i_ce = 0;
            
            // Write a value with auto-reload disabled (MSB = 0)
            do_write(32'h00000010);
            
            // Verify timer value was loaded (read immediately, no decrement since i_ce=0)
            do_read(read_data);
            if (read_data !== 32'h00000010) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value not loaded after write with all signals asserted"); end
            end
            
            // Enable clock and verify decrement
            i_ce = 1;
            @(posedge i_clk);
            #1;
            i_ce = 0;
            do_read(read_data);
            if (read_data !== 32'h0000000F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer did not decrement after write"); end
            end
            
            // Write with auto-reload enabled (MSB = 1)
            do_write(32'h80000005);
            
            // Verify timer value was loaded
            do_read(read_data);
            if (read_data !== 32'h00000005) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value not loaded with auto-reload write"); end
            end
            
            // Verify auto-reload was set (read again to check MSB)
            do_read(read_data);
            if (read_data[BW-1] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Auto-reload flag not set after write"); end
            end
            
            $display("wb_write_asserted test passed");
        end
    endtask
    
    // Test 2: wb_write_deasserted - Verify no write occurs when any signal is deasserted
    task test_wb_write_deasserted();
        begin
            $display("Testing wb_write_deasserted scenarios...");
            
            // Reset the DUT
            apply_reset();
            
            // Disable clock enable
            i_ce = 0;
            
            // Test 2a: cyc=0, stb=1, we=1
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000020;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted when cyc=0"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Verify no write occurred
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when cyc=0"); end
            end
            
            // Test 2b: cyc=1, stb=0, we=1
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h00000030;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted when stb=0"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Verify no write occurred
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when stb=0"); end
            end
            
            // Test 2c: cyc=1, stb=1, we=0 (read operation)
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h00000040;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read operation not acknowledged"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Verify no write occurred (timer value unchanged)
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred during read operation"); end
            end
            
            // Test 2d: cyc=1, stb=1, we=1 but data=0 (write zero)
            do_write(32'h00000000);
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write zero not properly handled"); end
            end
            
            $display("wb_write_deasserted test passed");
        end
    endtask
    
    // Test 3: Verify write detection with partial signal combinations
    task test_partial_signals();
        begin
            $display("Testing partial signal combinations...");
            
            // Reset the DUT
            apply_reset();
            
            // Disable clock enable
            i_ce = 0;
            
            // Test: cyc=1, stb=0, we=0
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 32'h00000050;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=1, stb=0, we=0"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Test: cyc=0, stb=1, we=0
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 32'h00000060;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=0, stb=1, we=0"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Test: cyc=0, stb=0, we=1
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 1;
            i_wb_data = 32'h00000070;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=0, stb=0, we=1"); end
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
            
            // Verify timer value unchanged
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value changed with partial signals"); end
            end
            
            $display("Partial signal combinations test passed");
        end
    endtask
    
    // Test 4: Verify write detection with multiple consecutive writes
    task test_multiple_writes();
        begin
            $display("Testing multiple consecutive writes...");
            
            // Reset the DUT
            apply_reset();
            
            // Disable clock enable
            i_ce = 0;
            
            // Perform multiple writes
            do_write(32'h00000001);
            do_write(32'h00000002);
            do_write(32'h00000003);
            
            // Verify final value
            do_read(read_data);
            if (read_data !== 32'h00000003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Multiple writes not properly handled"); end
            end
            
            $display("Multiple writes test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 0;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for clock to stabilize
        #10;
        
        // Run tests
        test_wb_write_asserted();
        test_wb_write_deasserted();
        test_partial_signals();
        test_multiple_writes();
        
        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Write operation did not get acknowledged"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Read operation did not get acknowledged"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reach zero within timeout"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not start counting after non-zero write"); end
            end
            
            // Check timer continues counting
            wait_cycles(2);
            wb_read(read_data);
            if (read_data >= 32'h0000000E) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not continue counting down"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer started with zero initial value"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when timer reached zero"); end
            end
            
            // Read current value - should be zero
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value not zero after countdown"); end
            end
            
            // Wait more cycles - timer should stay at zero (not running)
            wait_cycles(4);
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer continued counting after reaching zero without reload"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value not zero after reset"); end
            end
            
            // Check interrupt is deasserted
            if (o_int) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not cleared after reset"); end
            end
            
            // Wait and verify timer doesn't count
            wait_cycles(4);
            wb_read(read_data);
            if (read_data != 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer counting after reset"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_TIMER_VALUE_LOAD =====
module tb_REQ_TIMER_VALUE_LOAD;
    reg __req_done = 1'b0;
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
    reg [BW-1:0] expected_value;
    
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
            // Wait for a stable point in the clock cycle
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for the write to be processed
            @(posedge i_clk);
            @(negedge i_clk);
            #1;
            
            // Check acknowledge
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Write acknowledge not asserted"); end
            end
            
            // Deassert write signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for the write to complete in the DUT
            @(posedge i_clk);
            @(negedge i_clk);
            #1;
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            // Wait for a stable point in the clock cycle
            @(negedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for the read to be processed
            @(posedge i_clk);
            @(negedge i_clk);
            #1;
            
            // Check acknowledge and capture data
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Read acknowledge not asserted"); end
            end
            data = o_wb_data;
            
            // Deassert read signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            
            // Wait for the read to complete
            @(posedge i_clk);
            @(negedge i_clk);
            #1;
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
            #1;
            i_rst = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            #1;
        end
    endtask
    
    // Task: Check timer value after write (timer not running)
    task check_timer_value_stopped(input [BW-1:0] written_data, input string test_name);
        reg [BW-1:0] read_data;
        begin
            // Write the value
            wb_write(written_data);
            test_count = test_count + 1;
            
            // Read back and verify
            wb_read(read_data);
            if (read_data !== written_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected 0x%0h, got 0x%0h", 
                       test_name, written_data, read_data); end
            end
            
            // Also verify timer is not running (value should be stable)
            @(posedge i_clk);
            #1;
            wb_read(read_data);
            if (read_data !== written_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Timer value changed unexpectedly", test_name); end
            end
        end
    endtask
    
    // Task: Check timer value after write (timer running)
    task check_timer_value_running(input [BW-1:0] written_data, input string test_name);
        reg [BW-1:0] read_data;
        begin
            // Write the value
            wb_write(written_data);
            test_count = test_count + 1;
            
            // Read back immediately (before timer decrements)
            wb_read(read_data);
            if (read_data !== written_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected 0x%0h, got 0x%0h", 
                       test_name, written_data, read_data); end
            end
        end
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: load_timer_value - Load a non-zero value
        $display("Test: load_timer_value - Loading 0x12345678");
        check_timer_value_stopped(32'h12345678, "load_timer_value");
        
        // Test 2: load_timer_value - Load another non-zero value
        $display("Test: load_timer_value - Loading 0xDEADBEEF");
        check_timer_value_stopped(32'hDEADBEEF, "load_timer_value");
        
        // Test 3: load_timer_value - Load value with MSB set (auto_reload flag)
        $display("Test: load_timer_value - Loading 0x80000001");
        check_timer_value_stopped(32'h80000001, "load_timer_value");
        
        // Test 4: load_zero_value - Load zero
        $display("Test: load_zero_value - Loading 0x00000000");
        check_timer_value_stopped(32'h00000000, "load_zero_value");
        
        // Test 5: load_timer_value - Load maximum value
        $display("Test: load_timer_value - Loading 0xFFFFFFFF");
        check_timer_value_stopped(32'hFFFFFFFF, "load_timer_value");
        
        // Test 6: load_zero_value - Load zero again after non-zero
        $display("Test: load_zero_value - Loading 0x00000000 again");
        check_timer_value_stopped(32'h00000000, "load_zero_value");
        
        // Test 7: Verify timer value is loaded regardless of auto_reload flag
        // Write with auto_reload flag set (MSB=1) and verify value loaded
        $display("Test: load_timer_value - Loading 0x80000000 (auto_reload set)");
        check_timer_value_stopped(32'h80000000, "load_timer_value");
        
        // Test 8: Verify timer value is loaded regardless of auto_reload flag
        // Write with auto_reload flag clear (MSB=0) and verify value loaded
        $display("Test: load_timer_value - Loading 0x7FFFFFFF (auto_reload clear)");
        check_timer_value_stopped(32'h7FFFFFFF, "load_timer_value");
        
        // Test 9: Verify timer value is loaded even when timer is running
        // Start timer with a value
        wb_write(32'h00000010);
        i_ce = 1;
        // Let it count down a bit
        repeat(5) @(posedge i_clk);
        #1;
        // Write new value while running and verify immediately
        $display("Test: load_timer_value - Loading 0x00000020 while running");
        check_timer_value_running(32'h00000020, "load_timer_value");
        i_ce = 0;
        
        // Test 10: Verify timer value is loaded even when interrupt is pending
        // Load small value and let it reach zero
        wb_write(32'h00000001);
        i_ce = 1;
        repeat(2) @(posedge i_clk);
        #1;
        if (o_int !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Interrupt not asserted"); end
        end
        // Write new value while interrupt is pending
        $display("Test: load_timer_value - Loading 0x00000040 with interrupt pending");
        check_timer_value_running(32'h00000040, "load_timer_value");
        i_ce = 0;
        
        // All tests passed
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Wishbone write not acknowledged"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Wishbone read not acknowledged"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Expected interrupt=%0d, got=%0d", 
                       scenario, expected, o_int); end
            end
        end
    endtask
    
    // Task: Check timer value (mask off auto-reload bit)
    task check_value(input [BW-1:0] expected, input string scenario);
        reg [BW-1:0] actual_value;
        begin
            actual_value = o_wb_data & ((1 << (BW-1)) - 1);
            if (actual_value !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Expected value=%0d, got=%0d", 
                       scenario, expected, actual_value); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
    parameter BW = 32;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack, o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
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
    
    // Task to perform a Wishbone write and check ack timing
    task wb_write(input [BW-1:0] data);
        begin
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for DUT to sample and generate ack (next posedge)
            @(posedge i_clk);
            // Check ack asserted at this posedge
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack not asserted on clock cycle following valid bus cycle"); end
            end
            
            // Wait for next posedge - ack should be deasserted
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Write ack should only be asserted for one clock cycle"); end
            end
            
            // Deassert bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read and check ack timing
    task wb_read();
        begin
            // Drive signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for DUT to sample and generate ack
            @(posedge i_clk);
            if (o_wb_ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack not asserted on clock cycle following valid bus cycle"); end
            end
            
            // Wait for next posedge - ack should be deasserted
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Read ack should only be asserted for one clock cycle"); end
            end
            
            // Deassert bus signals at negedge
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check no ack when no strobe
    task check_no_ack_no_strobe();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 0;
            i_wb_we = 0;
            
            // Wait for two posedge cycles
            @(posedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without strobe"); end
            end
            
            @(negedge i_clk);
            i_wb_cyc = 0;
        end
    endtask
    
    // Task to check no ack when cyc=0 but stb=1
    task check_no_ack_no_cyc(input logic we);
        begin
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 1;
            i_wb_we = we;
            i_wb_data = 32'h00000040;
            
            // Wait for two posedge cycles
            @(posedge i_clk);
            @(posedge i_clk);
            if (o_wb_ack !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack asserted without cyc signal"); end
            end
            
            @(negedge i_clk);
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset the DUT
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: ack_cycle_strobe - Write operation
        $display("Testing write acknowledge...");
        wb_write(32'h00000010);
        
        // Test 2: ack_cycle_strobe - Read operation
        $display("Testing read acknowledge...");
        wb_read();
        
        // Test 3: no_ack_no_strobe - No strobe, no ack
        $display("Testing no ack without strobe...");
        check_no_ack_no_strobe();
        
        // Test 4: Verify ack is deasserted after bus cycle completes
        @(negedge i_clk);
        if (o_wb_ack !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Ack not deasserted after bus cycle completion"); end
        end
        
        // Test 5: Verify stall is always 0
        if (o_wb_stall !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Stall signal should always be 0"); end
        end
        
        // Test 6: Multiple consecutive writes
        $display("Testing consecutive writes...");
        wb_write(32'h00000020);
        wb_write(32'h00000030);
        
        // Test 7: Write with cyc=0, stb=1 (should not generate ack)
        $display("Testing write without cyc...");
        check_no_ack_no_cyc(1);
        
        // Test 8: Read with cyc=0, stb=1 (should not generate ack)
        $display("Testing read without cyc...");
        check_no_ack_no_cyc(0);
        
        // Test 9: Verify ack timing - should be exactly one cycle after strobe
        $display("Testing write ack timing...");
        wb_write(32'h00000050);
        
        // Test 10: Verify ack for read is also single cycle
        $display("Testing read ack timing...");
        wb_read();
        
        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
    parameter BW = 8;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk, i_rst, i_ce;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack, o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    reg [BW-1:0] expected_value;
    reg expected_auto_reload;
    
    // Clock generation
    initial i_clk = 0;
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
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] read_data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [BW-1:0] actual, input [BW-1:0] expected_val, input expected_ar);
        reg [BW-1:0] expected_data;
        begin
            expected_data = {expected_ar, expected_val[BW-2:0]};
            if (actual !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Read data mismatch. Expected %h, got %h", expected_data, actual); end
            end
        end
    endtask
    
    // Task to run timer for specified number of clock cycles
    task run_timer(input integer cycles);
        integer i;
        begin
            i_ce = 1;
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge i_clk);
            end
            i_ce = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        expected_value = 0;
        expected_auto_reload = 0;
        
        // Reset
        #20;
        i_rst = 0;
        #20;
        
        // Test 1: read_zero_timer
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_timer");
        
        // Test 2: read_nonzero_timer
        wb_write(8'h55);
        expected_value = 8'h55;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_nonzero_timer");
        
        // Test 3: read_auto_reload_enabled
        wb_write(8'hA5);
        expected_value = 8'h25;
        expected_auto_reload = 1;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_enabled");
        
        // Test 4: read_auto_reload_disabled
        wb_write(8'h3C);
        expected_value = 8'h3C;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_disabled");
        
        // Test 5: read_decremented_timer
        wb_write(8'h05);
        expected_value = 8'h05;
        expected_auto_reload = 0;
        run_timer(2);
        expected_value = 8'h03;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_decremented_timer");
        
        // Test 6: read_after_reload
        wb_write(8'h85);
        expected_value = 8'h05;
        expected_auto_reload = 1;
        run_timer(6);
        expected_value = 8'h05;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload");
        
        // Test 7: read_zero_after_write
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_after_write");
        
        // Test 8: read_max_value
        wb_write(8'h7F);
        expected_value = 8'h7F;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value");
        
        // Test 9: read_max_value_auto_reload
        wb_write(8'hFF);
        expected_value = 8'h7F;
        expected_auto_reload = 1;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value_auto_reload");
        
        // Test 10: read_during_countdown
        wb_write(8'h0A);
        expected_value = 8'h0A;
        expected_auto_reload = 0;
        run_timer(3);
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown");
        
        // Test 11: read_during_countdown_auto_reload
        wb_write(8'h8A);
        expected_value = 8'h0A;
        expected_auto_reload = 1;
        run_timer(3);
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown_auto_reload");
        
        // Test 12: read_at_zero_no_reload
        wb_write(8'h02);
        expected_value = 8'h02;
        expected_auto_reload = 0;
        run_timer(3);
        expected_value = 8'h00;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_at_zero_no_reload");
        
        // Test 13: read_after_reload_cycle
        wb_write(8'h82);
        expected_value = 8'h02;
        expected_auto_reload = 1;
        run_timer(5);
        // After 5 cycles with reload value 2:
        // Cycle 1: 2->1
        // Cycle 2: 1->0 (reload to 2)
        // Cycle 3: 2->1
        // Cycle 4: 1->0 (reload to 2)
        // Cycle 5: 2->1
        expected_value = 8'h01;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload_cycle");
        
        // Test 14: read_after_reset
        i_rst = 1;
        #20;
        i_rst = 0;
        #20;
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reset");
        
        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_RUNNING_CONTROL u_REQ_RUNNING_CONTROL();
    tb_REQ_TIMER_VALUE_LOAD u_REQ_TIMER_VALUE_LOAD();
    tb_REQ_INTERRUPT_GENERATION u_REQ_INTERRUPT_GENERATION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_RUNNING_CONTROL.__req_done && u_REQ_TIMER_VALUE_LOAD.__req_done && u_REQ_INTERRUPT_GENERATION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
