`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset"); end
            if (wr_gray_meta !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset"); end
            if (wr_gray_sync !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset"); end
            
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated correctly after writes"); end
            
            // Check rd_gray_reg captures current read gray code (should be 0)
            if (rd_gray_reg !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not capturing read pointer"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value"); end
            
            // Check rd_gray_reg still captures read pointer (should be 0)
            if (rd_gray_reg !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not stable"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on write reset"); end
            if (dut.rd_gray_meta !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on write reset"); end
            if (dut.rd_gray_sync !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on write reset"); end
            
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch after read operations"); end
            
            // Check that wr_gray_reg captures current write Gray code
            expected_gray = (dut.wr_ptr >> 1) ^ dut.wr_ptr;
            if (dut.wr_gray_reg !== expected_gray)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch after write operations"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled"); end
            
            // Verify the settled value matches expected Gray code
            expected_gray = (dut.rd_ptr >> 1) ^ dut.rd_ptr;
            if (dut.rd_gray_sync !== expected_gray)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync settled value mismatch"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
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
    
    // Testbench control
    integer wr_count = 0;
    integer rd_count = 0;
    integer expected_level = 0;
    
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
    
    // Task to write data
    task automatic write_fifo(input integer num_writes);
        integer i;
        begin
            for (i = 0; i < num_writes; i++) begin
                @(posedge wclk);
                #1;
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
                wr_count++;
                expected_level++;
            end
        end
    endtask
    
    // Task to read data
    task automatic read_fifo(input integer num_reads);
        integer i;
        begin
            for (i = 0; i < num_reads; i++) begin
                @(posedge rclk);
                #1;
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
                rd_count++;
                expected_level--;
            end
        end
    endtask
    
    // Task to check empty status
    task automatic check_empty(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (rempty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty should be 1 when FIFO is empty, got %b", scenario, rempty); end
            end
            if (ralmost_empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 1 when FIFO is empty, got %b", scenario, ralmost_empty); end
            end
        end
    endtask
    
    // Task to check not empty status
    task automatic check_not_empty(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (rempty !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty should be 0 when FIFO is not empty, got %b", scenario, rempty); end
            end
        end
    endtask
    
    // Task to check almost empty boundary
    task automatic check_almost_empty_boundary(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (ralmost_empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 1 at threshold %0d, got %b", scenario, ALMOST_EMPTY_THRESH, ralmost_empty); end
            end
        end
    endtask
    
    // Task to check above almost empty
    task automatic check_above_almost_empty(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (ralmost_empty !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 0 above threshold %0d, got %b", scenario, ALMOST_EMPTY_THRESH, ralmost_empty); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset both domains
        wrst_n = 0;
        rrst_n = 0;
        repeat (10) @(posedge wclk);
        #1;
        wrst_n = 1;
        rrst_n = 1;
        repeat (10) @(posedge wclk);
        #1;
        
        // Test 1: fifo_empty - Check empty status after reset
        check_empty("fifo_empty_after_reset");
        
        // Test 2: fifo_not_empty - Write one item and check not empty
        write_fifo(1);
        // Wait for CDC synchronization
        repeat (10) @(posedge rclk);
        #1;
        check_not_empty("fifo_not_empty_after_one_write");
        
        // Test 3: almost_empty_boundary - Write enough to reach threshold+1, then read to threshold
        // Write 2 more items (total 3)
        write_fifo(2);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        
        // Read 2 items to reach threshold (1 item left)
        read_fifo(2);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_almost_empty_boundary("almost_empty_boundary_at_threshold");
        
        // Test 4: above_almost_empty - Write one more item to be above threshold
        write_fifo(1);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_above_almost_empty("above_almost_empty_after_write");
        
        // Test 5: fifo_empty - Read remaining items to empty
        read_fifo(2);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_empty("fifo_empty_after_drain");
        
        // Test 6: fifo_not_empty - Write multiple items
        write_fifo(4);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_not_empty("fifo_not_empty_multiple_items");
        
        // Test 7: almost_empty_boundary - Read down to threshold
        read_fifo(3);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_almost_empty_boundary("almost_empty_boundary_after_reads");
        
        // Test 8: fifo_empty - Read last item
        read_fifo(1);
        // Wait for CDC
        repeat (10) @(posedge rclk);
        #1;
        check_empty("fifo_empty_final");
        
        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected conditions
    always @(posedge rclk) begin
        #1;
        if (rrst_n && ren && rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] Read attempted when FIFO is empty"); end
        end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
