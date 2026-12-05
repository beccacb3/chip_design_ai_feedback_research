module tb_REQ_READ_STATUS;
    // Parameters matching DUT defaults
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer test_num = 0;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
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
    task reset_fifo;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            @(posedge rclk);
            // Wait for CDC synchronization to settle
            repeat (8) @(posedge rclk);
        end
    endtask
    
    // Task to write data to FIFO
    task write_fifo;
        input integer num_writes;
        integer i;
        begin
            for (i = 0; i < num_writes; i++) begin
                @(posedge wclk);
                #1;
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
            // Wait for CDC synchronization to propagate
            repeat (8) @(posedge rclk);
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo;
        input integer num_reads;
        integer i;
        begin
            for (i = 0; i < num_reads; i++) begin
                @(posedge rclk);
                #1;
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
            // Wait for read pointer update to settle
            repeat (4) @(posedge rclk);
        end
    endtask
    
    // Task to check empty status
    task check_empty;
        input expected_empty;
        input [31:0] check_name;
        begin
            #1;
            if (rempty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %0s: expected rempty=%0b, got %0b", 
                       check_name, expected_empty, rempty);
            end
        end
    endtask
    
    // Task to check almost empty status
    task check_almost_empty;
        input expected_almost_empty;
        input [31:0] check_name;
        begin
            #1;
            if (ralmost_empty !== expected_almost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %0s: expected ralmost_empty=%0b, got %0b", 
                       check_name, expected_almost_empty, ralmost_empty);
            end
        end
    endtask
    
    // Task to check mem_ren when empty
    task check_mem_ren_empty;
        input [31:0] check_name;
        begin
            // Set ren and wait for empty status to propagate
            ren = 1;
            repeat (4) @(posedge rclk);
            #1;
            if (mem_ren !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %0s: mem_ren should be 0 when empty, got %0b", 
                       check_name, mem_ren);
            end
            ren = 0;
            repeat (2) @(posedge rclk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_empty - After reset, FIFO should be empty
        test_num = 1;
        check_empty(1, "fifo_empty_after_reset");
        check_almost_empty(1, "almost_empty_after_reset");
        
        // Test 2: fifo_not_empty - Write one item, FIFO should not be empty
        test_num = 2;
        write_fifo(1);
        check_empty(0, "fifo_not_empty_after_one_write");
        check_almost_empty(1, "almost_empty_after_one_write");
        
        // Test 3: almost_empty_boundary - Write enough to reach threshold+1
        test_num = 3;
        write_fifo(ALMOST_EMPTY_THRESH); // Now have threshold+1 items
        check_empty(0, "fifo_not_empty_at_boundary");
        check_almost_empty(0, "almost_empty_not_asserted_at_boundary");
        
        // Test 4: above_almost_empty - Write more items
        test_num = 4;
        write_fifo(2); // Now have threshold+3 items
        check_empty(0, "fifo_not_empty_above_threshold");
        check_almost_empty(0, "almost_empty_not_asserted_above_threshold");
        
        // Test 5: Read back to almost empty boundary
        test_num = 5;
        read_fifo(2); // Now have threshold+1 items
        check_empty(0, "fifo_not_empty_after_reads");
        check_almost_empty(0, "almost_empty_not_asserted_after_reads");
        
        // Test 6: Read to almost empty threshold
        test_num = 6;
        read_fifo(1); // Now have threshold items
        check_empty(0, "fifo_not_empty_at_threshold");
        check_almost_empty(1, "almost_empty_asserted_at_threshold");
        
        // Test 7: Read to empty
        test_num = 7;
        read_fifo(ALMOST_EMPTY_THRESH); // Now have 0 items
        check_empty(1, "fifo_empty_after_reads");
        check_almost_empty(1, "almost_empty_asserted_when_empty");
        
        // Test 8: Verify no reads when empty
        test_num = 8;
        check_mem_ren_empty("mem_ren_empty_check");
        
        // Test 9: Write and read to verify status transitions
        test_num = 9;
        write_fifo(1);
        check_empty(0, "fifo_not_empty_after_write");
        check_almost_empty(1, "almost_empty_asserted_with_one_item");
        
        read_fifo(1);
        check_empty(1, "fifo_empty_after_read");
        check_almost_empty(1, "almost_empty_asserted_after_read");
        
        // Test 10: Fill FIFO partially and check status
        test_num = 10;
        write_fifo(RAM_DEPTH/2);
        check_empty(0, "fifo_not_empty_half_full");
        check_almost_empty(0, "almost_empty_not_asserted_half_full");
        
        // Read all items
        read_fifo(RAM_DEPTH/2);
        check_empty(1, "fifo_empty_after_drain");
        check_almost_empty(1, "almost_empty_asserted_after_drain");
        
        // Test 11: Verify no underflow - attempt read when empty
        test_num = 11;
        check_mem_ren_empty("mem_ren_underflow_check");
        
        // Test 12: Write multiple items and verify status
        test_num = 12;
        write_fifo(3);
        check_empty(0, "fifo_not_empty_after_multiple_writes");
        check_almost_empty(0, "almost_empty_not_asserted_after_multiple_writes");
        
        // Read one item
        read_fifo(1);
        check_empty(0, "fifo_not_empty_after_one_read");
        check_almost_empty(0, "almost_empty_not_asserted_after_one_read");
        
        // Read to empty
        read_fifo(2);
        check_empty(1, "fifo_empty_after_final_reads");
        check_almost_empty(1, "almost_empty_asserted_after_final_reads");
        
        // All tests passed
        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end
    
    // Watchdog timer
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_READ_STATUS] Testbench timeout");
    end
    
endmodule
