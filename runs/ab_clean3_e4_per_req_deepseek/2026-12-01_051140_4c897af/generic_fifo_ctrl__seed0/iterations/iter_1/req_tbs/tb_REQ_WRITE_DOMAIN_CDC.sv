module tb_REQ_WRITE_DOMAIN_CDC;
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
    
    // Internal DUT signals for verification (via hierarchical access)
    reg [AWIDTH:0] wr_ptr, rd_ptr;
    reg [AWIDTH:0] wr_gray_reg, rd_gray_meta, rd_gray_sync;
    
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
    
    // Monitor internal signals on write clock edges
    always @(posedge wclk) begin
        #1; // Small delay to avoid sampling race
        wr_ptr = dut.wr_ptr;
        wr_gray_reg = dut.wr_gray_reg;
        rd_gray_meta = dut.rd_gray_meta;
        rd_gray_sync = dut.rd_gray_sync;
    end
    
    // Task to check write domain reset
    task check_write_domain_reset;
        begin
            // Assert write reset
            wrst_n = 0;
            @(posedge wclk);
            #2;
            if (wr_gray_reg !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on write reset");
            end
            if (rd_gray_meta !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on write reset");
            end
            if (rd_gray_sync !== 0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on write reset");
            end
            // Deassert reset
            wrst_n = 1;
        end
    endtask
    
    // Task to check read pointer crossing
    task check_read_pointer_crossing;
        begin
            integer i;
            reg [AWIDTH:0] expected_gray;
            reg [AWIDTH:0] rd_ptr_sampled;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            
            // Write some data to advance write pointer
            wen = 1;
            repeat (4) begin
                @(posedge wclk);
            end
            wen = 0;
            
            // Read some data to advance read pointer
            ren = 1;
            repeat (2) begin
                @(posedge rclk);
            end
            ren = 0;
            
            // Wait for synchronization to fully settle (15 write clock cycles)
            repeat (15) @(posedge wclk);
            #2;
            
            // Sample the read pointer from DUT
            rd_ptr_sampled = dut.rd_ptr;
            
            // Check that rd_gray_sync matches expected read pointer gray code
            expected_gray = (rd_ptr_sampled >> 1) ^ rd_ptr_sampled;
            if (rd_gray_sync !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch. Expected %h, got %h", 
                       expected_gray, rd_gray_sync);
            end
            
            // Check that wr_gray_reg captures current write gray code
            expected_gray = (dut.wr_ptr >> 1) ^ dut.wr_ptr;
            if (wr_gray_reg !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch. Expected %h, got %h",
                       expected_gray, wr_gray_reg);
            end
        end
    endtask
    
    // Task to check read pointer settled
    task check_read_pointer_settled;
        begin
            integer i;
            reg [AWIDTH:0] expected_gray;
            reg [AWIDTH:0] prev_rd_gray_sync;
            reg [AWIDTH:0] rd_ptr_sampled;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            
            // Write data
            wen = 1;
            repeat (4) @(posedge wclk);
            wen = 0;
            
            // Read data
            ren = 1;
            repeat (2) @(posedge rclk);
            ren = 0;
            
            // Wait for synchronization to settle (15 write clock cycles)
            repeat (15) @(posedge wclk);
            #2;
            
            // Capture settled value
            prev_rd_gray_sync = rd_gray_sync;
            
            // Wait more cycles to ensure stability
            repeat (5) @(posedge wclk);
            #2;
            
            // Check that value remains stable
            if (rd_gray_sync !== prev_rd_gray_sync) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled");
            end
            
            // Verify correct value using sampled read pointer
            rd_ptr_sampled = dut.rd_ptr;
            expected_gray = (rd_ptr_sampled >> 1) ^ rd_ptr_sampled;
            if (rd_gray_sync !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync settled to wrong value. Expected %h, got %h",
                       expected_gray, rd_gray_sync);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Wait for initial reset
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        
        // Test 1: Write domain reset
        check_write_domain_reset();
        
        // Test 2: Read pointer crossing
        check_read_pointer_crossing();
        
        // Test 3: Read pointer settled
        check_read_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Test timeout");
    end
    
endmodule
