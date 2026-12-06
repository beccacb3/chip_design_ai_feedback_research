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
    
    // Testbench signals
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_raddr;
    logic expected_mem_ren;
    logic expected_rempty;
    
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
    task check_read_state(input string scenario);
        // Check read pointer
        if (mem_raddr !== expected_raddr) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d", 
                   scenario, expected_raddr, mem_raddr);
        end
        
        // Check memory read enable
        if (mem_ren !== expected_mem_ren) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %0b, got %0b", 
                   scenario, expected_mem_ren, mem_ren);
        end
        
        // Check empty status
        if (rempty !== expected_rempty) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %0b, got %0b", 
                   scenario, expected_rempty, rempty);
        end
    endtask
    
    // Task to fill FIFO to a specific level
    task fill_fifo(input int num_writes);
        int i;
        for (i = 0; i < num_writes; i++) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to wait for read clock edge
    task wait_read_clk;
        @(posedge rclk);
        #1;
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        
        // Reset both domains
        wrst_n = 0;
        rrst_n = 0;
        repeat (2) begin
            @(posedge wclk);
            @(posedge rclk);
        end
        #1;
        wrst_n = 1;
        rrst_n = 1;
        
        // Wait for reset release to propagate
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Test 1: read_reset - Verify read pointer is cleared after reset
        // Fill FIFO with some data first
        fill_fifo(4);
        
        // Assert read reset
        rrst_n = 0;
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Check that read pointer is cleared
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        check_read_state("read_reset");
        
        // Release reset
        rrst_n = 1;
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Test 2: accepted_read - Verify read pointer advances on valid read
        // Fill FIFO with data
        fill_fifo(4);
        
        // Wait for read pointer to sync with write pointer
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Perform a read operation
        expected_rempty = 0;
        expected_mem_ren = 1;
        expected_raddr = 0;
        check_read_state("accepted_read_before");
        
        ren = 1;
        wait_read_clk;
        ren = 0;
        
        // Check that read pointer advanced
        expected_rd_ptr = 1;
        expected_raddr = 1;
        expected_mem_ren = 0;
        check_read_state("accepted_read_after");
        
        // Test 3: empty_read_request - Read request when FIFO is empty
        // Drain the FIFO
        repeat (8) begin
            ren = 1;
            wait_read_clk;
        end
        ren = 0;
        
        // Wait for empty to propagate
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Try to read when empty
        expected_rempty = 1;
        expected_mem_ren = 0;
        expected_raddr = expected_rd_ptr;
        check_read_state("empty_read_request_before");
        
        ren = 1;
        wait_read_clk;
        ren = 0;
        
        // Read pointer should not advance
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        check_read_state("empty_read_request_after");
        
        // Test 4: read_disabled - Read pointer stays when ren is low
        // Fill FIFO with data
        fill_fifo(4);
        
        // Wait for sync
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // No read operation
        expected_rempty = 0;
        expected_mem_ren = 0;
        expected_raddr = 0;
        check_read_state("read_disabled_before");
        
        // Wait several clock cycles with ren low
        repeat (3) begin
            wait_read_clk;
        end
        
        // Read pointer should not change
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        check_read_state("read_disabled_after");
        
        // Test 5: read_pointer_wrap - Read pointer wraps around
        // Fill FIFO completely
        fill_fifo(RAM_DEPTH);
        
        // Wait for sync
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Read all entries to wrap the pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            expected_rempty = 0;
            expected_mem_ren = 1;
            expected_raddr = i;
            check_read_state($sformatf("read_pointer_wrap_%0d_before", i));
            
            ren = 1;
            wait_read_clk;
            ren = 0;
            
            // Check pointer advanced
            expected_rd_ptr = (i + 1) % RAM_DEPTH;
            expected_raddr = expected_rd_ptr;
            expected_mem_ren = 0;
            check_read_state($sformatf("read_pointer_wrap_%0d_after", i));
        end
        
        // Verify wrap occurred
        if (expected_rd_ptr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: Pointer did not wrap to 0");
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_CONTROL] Testbench timeout");
    end
    
endmodule
