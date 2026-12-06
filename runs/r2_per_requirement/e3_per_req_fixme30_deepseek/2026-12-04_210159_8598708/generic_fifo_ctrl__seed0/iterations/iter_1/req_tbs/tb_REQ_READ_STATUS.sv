module tb_REQ_READ_STATUS;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk, rrst_n, ren, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench control
    int expected_level = 0;
    int writes_completed = 0;
    int reads_completed = 0;
    
    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        forever #7 rclk = ~rclk;
    end
    
    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );
    
    // Task to reset the FIFO
    task reset_fifo();
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        @(negedge wclk);
        @(negedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        @(negedge wclk);
        @(negedge rclk);
        expected_level = 0;
        writes_completed = 0;
        reads_completed = 0;
    endtask
    
    // Task to write data to FIFO
    task write_fifo(input int num_writes);
        int i;
        for (i = 0; i < num_writes; i++) begin
            @(negedge wclk);
            wen = 1;
            @(negedge wclk);
            wen = 0;
            writes_completed++;
            expected_level++;
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo(input int num_reads);
        int i;
        for (i = 0; i < num_reads; i++) begin
            @(negedge rclk);
            ren = 1;
            @(negedge rclk);
            ren = 0;
            reads_completed++;
            expected_level--;
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc_sync();
        repeat (10) @(negedge rclk);
    endtask
    
    // Task to check empty status
    task check_empty(input logic expected_empty, input string scenario);
        @(negedge rclk);
        if (rempty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected rempty=%0b, got %0b (level=%0d)", 
                   scenario, expected_empty, rempty, expected_level);
        end
    endtask
    
    // Task to check almost empty status
    task check_almost_empty(input logic expected_almost_empty, input string scenario);
        @(negedge rclk);
        if (ralmost_empty !== expected_almost_empty) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected ralmost_empty=%0b, got %0b (level=%0d)", 
                   scenario, expected_almost_empty, ralmost_empty, expected_level);
        end
    endtask
    
    // Task to check both status signals
    task check_status(input logic expected_empty, input logic expected_almost_empty, input string scenario);
        check_empty(expected_empty, scenario);
        check_almost_empty(expected_almost_empty, scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_empty - After reset, FIFO should be empty
        check_status(1'b1, 1'b1, "fifo_empty_after_reset");
        
        // Test 2: fifo_not_empty - Write one item, FIFO should not be empty
        write_fifo(1);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "fifo_not_empty_after_one_write");
        
        // Test 3: almost_empty_boundary - Write up to threshold+1 items
        // Write 2 more items (total 3, threshold is 1, so level=3 > threshold)
        write_fifo(2);
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "almost_empty_boundary_above_threshold");
        
        // Test 4: above_almost_empty - Write more items to be well above threshold
        write_fifo(2); // Total 5 items now
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "above_almost_empty_above_threshold");
        
        // Test 5: Read back to empty boundary
        // Read 4 items, leaving 1 item (level = 1 = threshold)
        read_fifo(4);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "almost_empty_boundary_at_threshold");
        
        // Test 6: Read last item to make FIFO empty
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b1, 1'b1, "fifo_empty_after_all_reads");
        
        // Test 7: Verify no reads when empty (mem_ren should be 0)
        @(negedge rclk);
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] fifo_empty: mem_ren should be 0 when empty");
        end
        
        // Test 8: Write and read to verify normal operation
        write_fifo(2);
        wait_cdc_sync();
        check_status(1'b0, 1'b0, "normal_operation_above_threshold");
        
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b0, 1'b1, "normal_operation_at_threshold");
        
        read_fifo(1);
        wait_cdc_sync();
        check_status(1'b1, 1'b1, "normal_operation_empty_after_reads");
        
        // Verify expected level matches actual operations
        if (expected_level != 0) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] Expected final level 0, got %0d", expected_level);
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_READ_STATUS] Simulation timeout");
    end
    
endmodule
