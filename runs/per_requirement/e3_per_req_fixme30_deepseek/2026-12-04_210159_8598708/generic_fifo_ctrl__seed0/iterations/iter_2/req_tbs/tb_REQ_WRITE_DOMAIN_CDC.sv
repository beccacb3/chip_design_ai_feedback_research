module tb_REQ_WRITE_DOMAIN_CDC;
    // Parameters matching DUT defaults
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH-2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end
    
    // Task to check write domain synchronization registers
    task check_write_domain_regs;
        input [AWIDTH:0] expected_wr_gray;
        input [AWIDTH:0] expected_rd_gray_meta;
        input [AWIDTH:0] expected_rd_gray_sync;
        input string check_name;
        begin
            // Sample after write clock edge
            @(posedge wclk);
            #1;
            
            if (dut.wr_gray_reg !== expected_wr_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - wr_gray_reg mismatch. Expected %0h, got %0h", 
                       check_name, expected_wr_gray, dut.wr_gray_reg);
            end
            
            if (dut.rd_gray_meta !== expected_rd_gray_meta) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - rd_gray_meta mismatch. Expected %0h, got %0h", 
                       check_name, expected_rd_gray_meta, dut.rd_gray_meta);
            end
            
            if (dut.rd_gray_sync !== expected_rd_gray_sync) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - rd_gray_sync mismatch. Expected %0h, got %0h", 
                       check_name, expected_rd_gray_sync, dut.rd_gray_sync);
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write;
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to perform read operation
    task do_read;
        begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
    endtask
    
    // Task to wait for synchronization to settle
    task wait_for_sync;
        input integer num_cycles;
        begin
            repeat (num_cycles) @(posedge wclk);
            #1;
        end
    endtask
    
    // Task to wait for read pointer to be captured and synchronized
    task wait_for_read_sync;
        begin
            // Wait for read pointer to be captured in rd_gray_reg (read domain)
            repeat (4) @(posedge rclk);
            #1;
            // Wait for synchronization through both stages in write domain
            // Need at least 2 write clock cycles for meta and sync stages
            // Use extra cycles to account for clock phase differences
            repeat (10) @(posedge wclk);
            #1;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Reset both domains
        @(negedge wclk);
        @(negedge rclk);
        #1;
        
        // Release resets
        wrst_n = 1;
        rrst_n = 1;
        
        // Wait for synchronization
        wait_for_sync(4);
        repeat (4) @(posedge rclk);
        #1;
        
        // Test 1: write_domain_reset - Check registers are cleared after reset
        check_write_domain_regs(0, 0, 0, "write_domain_reset");
        
        // Test 2: read_pointer_crossing - Perform reads and check synchronization
        // Perform 3 reads to advance read pointer
        repeat (3) begin
            do_read();
        end
        
        // Wait for read pointer to be captured and synchronized
        wait_for_read_sync();
        
        // After 3 reads, read pointer = 3 (binary), gray = 3 ^ (3>>1) = 3 ^ 1 = 2
        // Write pointer still 0, so wr_gray_reg = 0
        // After full synchronization, both meta and sync should be 2
        check_write_domain_regs(0, 2, 2, "read_pointer_crossing");
        
        // Test 3: read_pointer_settled - Verify stable synchronization
        // Perform more reads to advance further
        repeat (2) begin
            do_read();
        end
        
        // Wait for read pointer to be captured and synchronized
        wait_for_read_sync();
        
        // After 5 total reads, read pointer = 5 (binary), gray = 5 ^ (5>>1) = 5 ^ 2 = 7
        // Write pointer still 0
        check_write_domain_regs(0, 7, 7, "read_pointer_settled");
        
        // Test write pointer synchronization
        // Perform writes to advance write pointer
        repeat (3) begin
            do_write();
        end
        
        // Wait for write pointer to be captured in wr_gray_reg
        wait_for_sync(2);
        
        // After 3 writes, write pointer = 3 (binary), gray = 3 ^ (3>>1) = 2
        // Read pointer still 5, gray = 7
        // rd_gray_meta and rd_gray_sync should still be 7 (no new reads)
        check_write_domain_regs(2, 7, 7, "write_pointer_capture");
        
        // Test write reset clears synchronization registers
        // Assert write reset
        @(negedge wclk);
        wrst_n = 0;
        @(posedge wclk);
        #1;
        
        // Check all write domain registers are cleared
        check_write_domain_regs(0, 0, 0, "write_reset_clears_regs");
        
        // Release write reset
        @(negedge wclk);
        wrst_n = 1;
        
        // Final synchronization check
        wait_for_sync(4);
        
        // After reset, pointers should be 0
        check_write_domain_regs(0, 0, 0, "post_reset_sync");
        
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end
    
endmodule
