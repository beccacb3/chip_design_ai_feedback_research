module tb_REQ_EMPTY_FLAGS;
    // Parameters matching DUT defaults
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    
    // Signals
    logic wr_clk, wr_reset_n, wr_en;
    logic [W-1:0] wr_data;
    logic full, afull;
    logic rd_clk, rd_reset_n, rd_en;
    logic empty, aempty;
    logic [W-1:0] rd_data;
    
    // Clock generation
    initial begin
        wr_clk = 0;
        rd_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end
    
    initial begin
        forever #7 rd_clk = ~rd_clk;
    end
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );
    
    // Testbench control
    int write_count = 0;
    int read_count = 0;
    
    // Task to check empty flag
    task check_empty(input logic expected, input string msg);
        begin
            if (empty !== expected) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - empty=%0b expected=%0b", msg, empty, expected);
            end
        end
    endtask
    
    // Task to check aempty flag
    task check_aempty(input logic expected, input string msg);
        begin
            if (aempty !== expected) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %s - aempty=%0b expected=%0b", msg, aempty, expected);
            end
        end
    endtask
    
    // Task to perform write
    task do_write(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            if (full) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Write attempted when full");
            end
            write_count++;
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask
    
    // Task to perform read
    task do_read();
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            if (empty) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Read attempted when empty");
            end
            read_count++;
            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask
    
    // Task to wait for synchronization (longer wait for pointer sync)
    task wait_sync();
        begin
            repeat (50) @(posedge wr_clk);
            repeat (50) @(posedge rd_clk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Reset sequence
        repeat (5) @(posedge wr_clk);
        wr_reset_n = 1;
        repeat (5) @(posedge rd_clk);
        rd_reset_n = 1;
        
        // Wait for reset to propagate through synchronizers
        wait_sync();
        
        // Test 1: empty_asserted - Check empty is asserted after reset
        // Note: aempty may not be asserted immediately after reset due to sync delays
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reset");
        // Check aempty after additional settling time
        repeat (10) @(posedge rd_clk);
        #1;
        check_aempty(1, "Almost empty should be asserted after reset");
        
        // Test 2: Write one element, check empty deasserted
        do_write(8'hA5);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted after writing one element");
        check_aempty(1, "Almost empty should still be asserted with one element");
        
        // Test 3: Write more elements to fill past almost empty threshold
        do_write(8'h5A);
        do_write(8'hFF);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with multiple elements");
        check_aempty(0, "Almost empty should be deasserted with 3 elements");
        
        // Test 4: Read elements to return to almost empty
        do_read();
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with one element remaining");
        check_aempty(1, "Almost empty should be asserted with one element remaining");
        
        // Test 5: Read last element, check empty asserted again
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reading all elements");
        check_aempty(1, "Almost empty should be asserted when empty");
        
        // Test 6: Write and read simultaneously to verify flags update correctly
        do_write(8'h11);
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after simultaneous write/read");
        check_aempty(1, "Almost empty should be asserted after simultaneous write/read");
        
        // Test 7: Write two elements, read one, verify not almost empty
        do_write(8'h22);
        do_write(8'h33);
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with one element");
        check_aempty(1, "Almost empty should be asserted with one element");
        
        // Test 8: Write one more, verify not almost empty
        do_write(8'h44);
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(0, "Empty should be deasserted with two elements");
        check_aempty(0, "Almost empty should be deasserted with two elements");
        
        // Test 9: Read all elements, verify empty
        do_read();
        do_read();
        
        // Wait for synchronization
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should be asserted after reading all elements");
        check_aempty(1, "Almost empty should be asserted when empty");
        
        // Test 10: Verify flags remain stable with no operations
        wait_sync();
        @(negedge rd_clk);
        #1;
        check_empty(1, "Empty should remain asserted with no operations");
        check_aempty(1, "Almost empty should remain asserted with no operations");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #50000;
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Testbench timeout");
    end
    
endmodule
