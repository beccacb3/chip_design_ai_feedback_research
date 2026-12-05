module tb_REQ_READ_DOMAIN_CDC;
    // Parameters matching DUT defaults
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk, rrst_n, ren;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Internal signals for checking (hierarchical references)
    // These are used to verify internal synchronization registers
    logic [AWIDTH:0] rd_gray_reg, wr_gray_meta, wr_gray_sync;
    logic [AWIDTH:0] wr_gray_reg, rd_gray_meta, rd_gray_sync;
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    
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
    
    // Monitor internal signals
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rd_gray_reg = 0;
            wr_gray_meta = 0;
            wr_gray_sync = 0;
        end else begin
            rd_gray_reg = dut.rd_gray_reg;
            wr_gray_meta = dut.wr_gray_meta;
            wr_gray_sync = dut.wr_gray_sync;
        end
    end
    
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wr_gray_reg = 0;
            rd_gray_meta = 0;
            rd_gray_sync = 0;
        end else begin
            wr_gray_reg = dut.wr_gray_reg;
            rd_gray_meta = dut.rd_gray_meta;
            rd_gray_sync = dut.rd_gray_sync;
        end
    end
    
    // Task to check read domain reset
    task check_read_domain_reset;
        begin
            // Assert read reset
            rrst_n = 0;
            @(negedge rclk);
            @(posedge rclk);
            #1;
            
            // Check all read domain sync registers are zero
            if (rd_gray_reg !== 0) 
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset");
            if (wr_gray_meta !== 0) 
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset");
            if (wr_gray_sync !== 0) 
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset");
            
            // Deassert read reset
            rrst_n = 1;
            @(posedge rclk);
            #1;
        end
    endtask
    
    // Task to check write pointer crossing
    task check_write_pointer_crossing;
        begin
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(posedge wclk);
            @(posedge rclk);
            #1;
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            @(posedge rclk);
            #1;
            
            // Write 3 items to FIFO
            repeat (3) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
            
            // Wait for synchronization
            repeat (4) @(posedge rclk);
            #1;
            
            // Check that write gray code has propagated to read domain
            // Expected write pointer = 3 (binary), gray = 3'b010
            if (wr_gray_sync !== 3'b010)
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated correctly after writes");
            
            // Check rd_gray_reg captures current read gray code (should be 0)
            if (rd_gray_reg !== 0)
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not capturing read pointer");
        end
    endtask
    
    // Task to check write pointer settled
    task check_write_pointer_settled;
        begin
            // Write more items to change write pointer
            repeat (2) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
            
            // Wait for synchronization to settle
            repeat (4) @(posedge rclk);
            #1;
            
            // Expected write pointer = 5 (binary), gray = 3'b111
            if (wr_gray_sync !== 3'b111)
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value");
            
            // Check rd_gray_reg still captures read pointer (should be 0)
            if (rd_gray_reg !== 0)
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not stable");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Release resets
        @(posedge wclk);
        @(posedge rclk);
        #1;
        wrst_n = 1;
        rrst_n = 1;
        @(posedge wclk);
        @(posedge rclk);
        #1;
        
        // Test 1: Read domain reset
        $display("Testing read domain reset...");
        check_read_domain_reset();
        
        // Test 2: Write pointer crossing
        $display("Testing write pointer crossing...");
        check_write_pointer_crossing();
        
        // Test 3: Write pointer settled
        $display("Testing write pointer settled...");
        check_write_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout");
    end
    
endmodule
