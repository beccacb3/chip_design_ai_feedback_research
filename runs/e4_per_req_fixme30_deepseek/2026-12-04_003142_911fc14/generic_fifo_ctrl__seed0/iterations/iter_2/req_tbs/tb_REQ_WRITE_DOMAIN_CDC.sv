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
    // These are used to check internal synchronization registers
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
    
    // Monitor internal signals
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wr_ptr <= 0;
            wr_gray_reg <= 0;
            rd_gray_meta <= 0;
            rd_gray_sync <= 0;
        end else begin
            wr_ptr <= dut.wr_ptr;
            wr_gray_reg <= dut.wr_gray_reg;
            rd_gray_meta <= dut.rd_gray_meta;
            rd_gray_sync <= dut.rd_gray_sync;
        end
    end
    
    // Task to check write domain reset
    task check_write_domain_reset;
        begin
            // Apply reset
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(negedge wclk);
            @(posedge wclk);
            #1;
            
            // Check all write domain sync registers are zero
            if (dut.wr_gray_reg !== 0)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on write reset");
            if (dut.rd_gray_meta !== 0)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on write reset");
            if (dut.rd_gray_sync !== 0)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on write reset");
            
            // Release resets
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            #1;
        end
    endtask
    
    // Task to check read pointer crossing
    task check_read_pointer_crossing;
        begin
            integer i;
            reg [AWIDTH:0] expected_gray;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(negedge wclk);
            @(posedge wclk);
            #1;
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            #1;
            
            // Perform multiple read operations to advance read pointer
            for (i = 0; i < 4; i = i + 1) begin
                // Write data first to avoid empty condition
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
                
                // Read operation
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
            
            // Wait for synchronization to complete
            repeat (5) @(posedge wclk);
            #1;
            
            // Check that rd_gray_sync matches the read pointer Gray code
            expected_gray = (dut.rd_ptr >> 1) ^ dut.rd_ptr;
            if (dut.rd_gray_sync !== expected_gray)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch after read operations");
            
            // Check that wr_gray_reg captures current write Gray code
            expected_gray = (dut.wr_ptr >> 1) ^ dut.wr_ptr;
            if (dut.wr_gray_reg !== expected_gray)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch after write operations");
        end
    endtask
    
    // Task to check read pointer settled
    task check_read_pointer_settled;
        begin
            reg [AWIDTH:0] expected_gray;
            reg [AWIDTH:0] prev_rd_gray_sync;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(negedge wclk);
            @(posedge wclk);
            #1;
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            #1;
            
            // Perform a single read operation
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
            
            // Wait for synchronization to settle
            repeat (10) @(posedge wclk);
            #1;
            
            // Capture current value
            prev_rd_gray_sync = dut.rd_gray_sync;
            
            // Wait more cycles to ensure stability
            repeat (5) @(posedge wclk);
            #1;
            
            // Check that the value has settled (no more changes)
            if (dut.rd_gray_sync !== prev_rd_gray_sync)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled");
            
            // Verify the settled value matches expected Gray code
            expected_gray = (dut.rd_ptr >> 1) ^ dut.rd_ptr;
            if (dut.rd_gray_sync !== expected_gray)
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync settled value mismatch");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Wait for initial reset
        @(posedge wclk);
        #1;
        
        // Test scenario 1: Write domain reset
        check_write_domain_reset();
        
        // Test scenario 2: Read pointer crossing
        check_read_pointer_crossing();
        
        // Test scenario 3: Read pointer settled
        check_read_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Test timeout");
    end
    
endmodule
