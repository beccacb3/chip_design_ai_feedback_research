module tb_REQ_READ_CONTROL;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk = 0;
    logic wrst_n = 0;
    logic wen = 0;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk = 0;
    logic rrst_n = 0;
    logic ren = 0;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench variables
    logic [AWIDTH:0] expected_rd_ptr = 0;
    logic [AWIDTH:0] expected_mem_raddr = 0;
    logic expected_mem_ren = 0;
    logic expected_rempty = 1;
    logic expected_ralmost_empty = 1;
    int error_count = 0;
    
    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;
    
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
    
    // Task to check read pointer and related signals
    task check_read_state;
        input [AWIDTH:0] expected_ptr;
        input string check_name;
        begin
            if (mem_raddr !== expected_ptr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s - mem_raddr mismatch. Expected %0d, got %0d", 
                       check_name, expected_ptr, mem_raddr);
            end
            if (mem_ren !== expected_mem_ren) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s - mem_ren mismatch. Expected %0b, got %0b", 
                       check_name, expected_mem_ren, mem_ren);
            end
        end
    endtask
    
    // Task to check empty status
    task check_empty_status;
        input logic expected_empty;
        input string check_name;
        begin
            if (rempty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] %s - rempty mismatch. Expected %0b, got %0b", 
                       check_name, expected_empty, rempty);
            end
        end
    endtask
    
    // Task to perform write operation to fill FIFO
    task write_fifo;
        input int num_writes;
        begin
            for (int i = 0; i < num_writes; i++) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
        end
    endtask
    
    // Task to perform read operation
    task read_fifo;
        input int num_reads;
        begin
            for (int i = 0; i < num_reads; i++) begin
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
        end
    endtask
    
    // Initial reset sequence
    initial begin
        // Apply resets
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Release resets
        repeat (2) @(negedge wclk);
        wrst_n = 1;
        repeat (2) @(negedge rclk);
        rrst_n = 1;
        
        // Wait for reset to propagate
        repeat (2) @(posedge rclk);
        #1;
        
        // Test 1: read_reset - Check read pointer is cleared after reset
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        expected_ralmost_empty = 1;
        
        check_read_state(expected_rd_ptr, "read_reset");
        check_empty_status(expected_rempty, "read_reset");
        
        // Test 2: empty_read_request - Read request when FIFO is empty
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Read pointer should not advance when FIFO is empty
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 1; // mem_ren follows ren when not early read
        check_read_state(expected_rd_ptr, "empty_read_request");
        check_empty_status(1, "empty_read_request");
        
        // Test 3: Fill FIFO partially for read tests
        // Write 4 items to FIFO
        write_fifo(4);
        
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        #1;
        
        // Update expected empty status
        expected_rempty = 0;
        expected_ralmost_empty = 0;
        check_empty_status(expected_rempty, "after_fill");
        
        // Test 4: read_disabled - No read enable, pointer should not advance
        @(negedge rclk);
        ren = 0;
        @(posedge rclk);
        #1;
        
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 0;
        check_read_state(expected_rd_ptr, "read_disabled");
        
        // Test 5: accepted_read - Read when FIFO has data
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Read pointer should advance by 1
        expected_rd_ptr = 1;
        expected_mem_raddr = 1;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "accepted_read");
        
        // Test 6: Multiple accepted reads
        read_fifo(2);
        
        expected_rd_ptr = 3;
        expected_mem_raddr = 3;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "multiple_reads");
        
        // Test 7: read_pointer_wrap - Fill FIFO and read all to wrap pointer
        // First, fill FIFO completely
        write_fifo(4); // Now FIFO has 4 items (indices 3-6)
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Read all 4 items to wrap pointer
        read_fifo(4);
        
        // After reading 4 items, pointer should wrap from 3 to 0
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "read_pointer_wrap");
        
        // Test 8: Read after wrap
        // Write 1 item
        write_fifo(1);
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Read it
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        expected_rd_ptr = 1;
        expected_mem_raddr = 1;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "read_after_wrap");
        
        // Test 9: Read until empty
        // Write 2 items
        write_fifo(2);
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Read both items
        read_fifo(2);
        
        // FIFO should be empty now
        expected_rd_ptr = 3;
        expected_mem_raddr = 3;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "read_until_empty");
        
        // Wait for CDC to update empty status
        repeat (4) @(posedge rclk);
        #1;
        
        expected_rempty = 1;
        expected_ralmost_empty = 1;
        check_empty_status(expected_rempty, "read_until_empty");
        
        // Test 10: Read request when empty after wrap
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Pointer should not advance
        expected_rd_ptr = 3;
        expected_mem_raddr = 3;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "empty_after_wrap");
        check_empty_status(1, "empty_after_wrap");
        
        // Test 11: Reset during operation
        // Write some data first
        write_fifo(2);
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Assert read reset
        @(negedge rclk);
        rrst_n = 0;
        @(posedge rclk);
        #1;
        rrst_n = 1;
        
        // Check pointer is cleared
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 0;
        check_read_state(expected_rd_ptr, "reset_during_operation");
        
        // Wait for CDC to update empty status
        repeat (4) @(posedge rclk);
        #1;
        
        expected_rempty = 1;
        expected_ralmost_empty = 1;
        check_empty_status(expected_rempty, "reset_during_operation");
        
        // Test 12: Sequential reads with gaps
        // Write 3 items
        write_fifo(3);
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Read 1, skip 1, read 1
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        expected_rd_ptr = 1;
        expected_mem_raddr = 1;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "sequential_read_1");
        
        // Skip one cycle
        @(negedge rclk);
        ren = 0;
        @(posedge rclk);
        #1;
        
        expected_rd_ptr = 1;
        expected_mem_raddr = 1;
        expected_mem_ren = 0;
        check_read_state(expected_rd_ptr, "sequential_read_skip");
        
        // Read again
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        expected_rd_ptr = 2;
        expected_mem_raddr = 2;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "sequential_read_2");
        
        // Test 13: Read pointer wrap at maximum
        // Fill FIFO completely
        write_fifo(5); // Fill remaining 5 slots
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        // Read all 8 items to wrap completely
        read_fifo(8);
        
        // Pointer should wrap to 0
        expected_rd_ptr = 0;
        expected_mem_raddr = 0;
        expected_mem_ren = 1;
        check_read_state(expected_rd_ptr, "full_wrap");
        
        // Wait for CDC
        repeat (4) @(posedge rclk);
        #1;
        
        expected_rempty = 1;
        expected_ralmost_empty = 1;
        check_empty_status(expected_rempty, "full_wrap");
        
        // All tests passed
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end
    
    // Monitor for unexpected errors
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_CONTROL] Testbench timeout");
    end
    
endmodule
