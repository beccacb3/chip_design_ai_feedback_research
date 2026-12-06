module tb_REQ_WB_WRITE_DETECTION;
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write operation did not acknowledge");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read operation did not acknowledge");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value not loaded after write with all signals asserted");
            end
            
            // Enable clock and verify decrement
            i_ce = 1;
            @(posedge i_clk);
            #1;
            i_ce = 0;
            do_read(read_data);
            if (read_data !== 32'h0000000F) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer did not decrement after write");
            end
            
            // Write with auto-reload enabled (MSB = 1)
            do_write(32'h80000005);
            
            // Verify timer value was loaded
            do_read(read_data);
            if (read_data !== 32'h00000005) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value not loaded with auto-reload write");
            end
            
            // Verify auto-reload was set (read again to check MSB)
            do_read(read_data);
            if (read_data[BW-1] !== 1) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Auto-reload flag not set after write");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted when cyc=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when cyc=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted when stb=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when stb=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read operation not acknowledged");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred during read operation");
            end
            
            // Test 2d: cyc=1, stb=1, we=1 but data=0 (write zero)
            do_write(32'h00000000);
            do_read(read_data);
            if (read_data !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write zero not properly handled");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=1, stb=0, we=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=0, stb=1, we=0");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Acknowledge asserted with cyc=0, stb=0, we=1");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Timer value changed with partial signals");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Multiple writes not properly handled");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Testbench timeout");
    end

endmodule
