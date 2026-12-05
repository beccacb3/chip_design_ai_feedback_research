`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Internal signals for checking (hierarchical references)
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    logic [AWIDTH:0] wr_gray, rd_gray;
    logic [AWIDTH:0] wr_gray_reg, rd_gray_reg;
    logic [AWIDTH:0] wr_gray_meta, rd_gray_meta;
    logic [AWIDTH:0] wr_gray_sync, rd_gray_sync;
    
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
    
    // Hierarchical references to internal signals
    assign wr_ptr = dut.wr_ptr;
    assign rd_ptr = dut.rd_ptr;
    assign wr_gray = dut.wr_gray;
    assign rd_gray = dut.rd_gray;
    assign wr_gray_reg = dut.wr_gray_reg;
    assign rd_gray_reg = dut.rd_gray_reg;
    assign wr_gray_meta = dut.wr_gray_meta;
    assign rd_gray_meta = dut.rd_gray_meta;
    assign wr_gray_sync = dut.wr_gray_sync;
    assign rd_gray_sync = dut.rd_gray_sync;
    
    // Testbench control
    initial begin
        // Initialize inputs
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Release resets
        @(posedge wclk);
        #1 wrst_n = 1;
        @(posedge rclk);
        #1 rrst_n = 1;
        
        // Test 1: read_domain_reset - Check sync registers cleared on read reset
        test_read_domain_reset();
        
        // Test 2: write_pointer_crossing - Check write pointer propagates through sync
        test_write_pointer_crossing();
        
        // Test 3: write_pointer_settled - Check sync registers settle after writes
        test_write_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Test read domain reset clears sync registers
    task test_read_domain_reset();
        logic [AWIDTH:0] expected_zero;
        expected_zero = '0;
        
        // Assert read reset
        @(negedge rclk);
        rrst_n = 0;
        
        // Wait for reset to propagate
        repeat (3) @(posedge rclk);
        #1;
        
        // Check all read domain sync registers are zero
        if (rd_gray_reg !== expected_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset"); end
        if (wr_gray_meta !== expected_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset"); end
        if (wr_gray_sync !== expected_zero)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset"); end
        
        // Release read reset
        @(negedge rclk);
        rrst_n = 1;
        #1;
        
        $display("  read_domain_reset: PASS");
    endtask
    
    // Task: Test write pointer crossing through synchronizer
    task test_write_pointer_crossing();
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_wr_gray_sync;
        
        // Perform some writes to advance write pointer
        @(negedge wclk);
        wen = 1;
        repeat (3) @(posedge wclk);
        #1;
        wen = 0;
        
        // Capture expected write gray code
        expected_wr_gray = wr_gray;
        
        // Wait for synchronization to complete (2 read clock cycles)
        repeat (4) @(posedge rclk);
        #1;
        
        // Check rd_gray_reg captures current read gray code
        if (rd_gray_reg !== rd_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not capturing read gray code"); end
        
        // Check write gray code passed through synchronizer
        if (wr_gray_meta !== expected_wr_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not capturing write gray code"); end
        
        // Check final synchronized value (may need more cycles for full propagation)
        repeat (2) @(posedge rclk);
        #1;
        
        if (wr_gray_sync !== expected_wr_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value"); end
        
        $display("  write_pointer_crossing: PASS");
    endtask
    
    // Task: Test write pointer settled state
    task test_write_pointer_settled();
        logic [AWIDTH:0] expected_wr_gray;
        logic [AWIDTH:0] expected_rd_gray;
        
        // Perform more writes to create a known state
        @(negedge wclk);
        wen = 1;
        repeat (2) @(posedge wclk);
        #1;
        wen = 0;
        
        // Capture expected values
        expected_wr_gray = wr_gray;
        expected_rd_gray = rd_gray;
        
        // Wait for synchronization to complete
        repeat (6) @(posedge rclk);
        #1;
        
        // Check all sync registers have settled
        if (rd_gray_reg !== expected_rd_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not settled"); end
        if (wr_gray_meta !== expected_wr_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not settled"); end
        if (wr_gray_sync !== expected_wr_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled"); end
        
        // Verify no further changes after settling
        repeat (2) @(posedge rclk);
        #1;
        
        if (wr_gray_sync !== expected_wr_gray)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync changed after settling"); end
        
        $display("  write_pointer_settled: PASS");
    endtask
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_LEVELS =====
module tb_REQ_FIFO_LEVELS;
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
    
    // Task to reset both domains
    task reset_dut;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            repeat (5) @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            repeat (5) @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task to perform writes
    task write_data(input integer num_writes);
        integer i;
        begin
            for (i = 0; i < num_writes; i = i + 1) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
        end
    endtask
    
    // Task to perform reads
    task read_data(input integer num_reads);
        integer i;
        begin
            for (i = 0; i < num_reads; i = i + 1) begin
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
        end
    endtask
    
    // Task to check write level (write pointer - sync read pointer)
    task check_write_level(input integer expected_level, input string scenario);
        integer wr_ptr_val, sync_rd_ptr_val, actual_level;
        begin
            // Sample after settling
            #1;
            wr_ptr_val = mem_waddr;
            // Read pointer synchronized to write domain - we can infer from mem_raddr
            // For synchronous testing, use mem_raddr as the read pointer
            sync_rd_ptr_val = mem_raddr;
            actual_level = (wr_ptr_val - sync_rd_ptr_val) & ((1 << (AWIDTH+1)) - 1);
            
            if (actual_level !== expected_level) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected write level %0d, got %0d (wr_ptr=%0d, rd_ptr=%0d)", 
                       scenario, expected_level, actual_level, wr_ptr_val, sync_rd_ptr_val); end
            end
        end
    endtask
    
    // Task to check read level (sync write pointer - read pointer)
    task check_read_level(input integer expected_level, input string scenario);
        integer rd_ptr_val, sync_wr_ptr_val, actual_level;
        begin
            // Sample after settling
            #1;
            rd_ptr_val = mem_raddr;
            // Write pointer synchronized to read domain - use mem_waddr
            sync_wr_ptr_val = mem_waddr;
            actual_level = (sync_wr_ptr_val - rd_ptr_val) & ((1 << (AWIDTH+1)) - 1);
            
            if (actual_level !== expected_level) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected read level %0d, got %0d (wr_ptr=%0d, rd_ptr=%0d)", 
                       scenario, expected_level, actual_level, sync_wr_ptr_val, rd_ptr_val); end
            end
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
        
        // Reset
        reset_dut();
        
        // Test 1: write_level_zero - FIFO empty, write level should be 0
        test_num = 1;
        check_write_level(0, "write_level_zero");
        check_read_level(0, "read_level_zero");
        
        // Test 2: write_level_nonzero - Write some data, check write level
        test_num = 2;
        write_data(3);
        // Wait for CDC synchronization
        repeat (10) @(posedge wclk);
        check_write_level(3, "write_level_nonzero");
        
        // Test 3: read_level_nonzero - After writes, read level should match
        test_num = 3;
        check_read_level(3, "read_level_nonzero");
        
        // Test 4: read_level_zero - Read all data, check read level returns to 0
        test_num = 4;
        read_data(3);
        // Wait for CDC synchronization
        repeat (10) @(posedge rclk);
        check_read_level(0, "read_level_zero");
        check_write_level(0, "write_level_zero_after_read");
        
        // Test 5: Write more data and verify both levels
        test_num = 5;
        write_data(5);
        repeat (10) @(posedge wclk);
        check_write_level(5, "write_level_nonzero_5");
        check_read_level(5, "read_level_nonzero_5");
        
        // Test 6: Partial read - verify levels update correctly
        test_num = 6;
        read_data(2);
        repeat (10) @(posedge rclk);
        check_read_level(3, "read_level_after_partial_read");
        check_write_level(3, "write_level_after_partial_read");
        
        // Test 7: Fill to almost full and verify levels
        test_num = 7;
        write_data(2); // Now at 5 items (RAM_DEPTH-3)
        repeat (10) @(posedge wclk);
        check_write_level(5, "write_level_almost_full");
        check_read_level(5, "read_level_almost_full");
        
        // Test 8: Fill to full and verify levels
        test_num = 8;
        write_data(2); // Now at 7 items (RAM_DEPTH-1)
        repeat (10) @(posedge wclk);
        check_write_level(7, "write_level_full");
        check_read_level(7, "read_level_full");
        
        // Test 9: Read all and verify levels return to zero
        test_num = 9;
        read_data(7);
        repeat (10) @(posedge rclk);
        check_read_level(0, "read_level_zero_final");
        check_write_level(0, "write_level_zero_final");
        
        // Test 10: Wrap-around test - write more than depth
        test_num = 10;
        write_data(3);
        read_data(1);
        write_data(2);
        repeat (10) @(posedge wclk);
        // Expected: 3 writes - 1 read + 2 writes = 4 items
        check_write_level(4, "write_level_wrap_around");
        check_read_level(4, "read_level_wrap_around");
        
        // Test 11: Verify levels with mixed operations
        test_num = 11;
        read_data(2);
        write_data(1);
        repeat (10) @(posedge wclk);
        // Expected: 4 - 2 + 1 = 3 items
        check_write_level(3, "write_level_mixed");
        check_read_level(3, "read_level_mixed");
        
        // Test 12: Verify zero level after draining
        test_num = 12;
        read_data(3);
        repeat (10) @(posedge rclk);
        check_read_level(0, "read_level_zero_drained");
        check_write_level(0, "write_level_zero_drained");
        
        // All tests passed
        $display("PASS: [REQ_FIFO_LEVELS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // Derived threshold: almost full when level >= RAM_DEPTH - ALMOST_FULL_THRESH
    localparam ALMOST_FULL_LEVEL = RAM_DEPTH - ALMOST_FULL_THRESH; // = 2
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench control
    integer write_count;
    integer expected_level;
    
    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        forever #10 rclk = ~rclk;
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
            @(negedge wclk);
            @(negedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            write_count = 0;
            expected_level = 0;
            @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task to perform a write operation
    task write_operation;
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            if (mem_wen) begin
                write_count = write_count + 1;
                expected_level = expected_level + 1;
            end
            @(negedge wclk);
            wen = 0;
        end
    endtask
    
    // Task to perform a read operation
    task read_operation;
        begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            if (mem_ren) begin
                expected_level = expected_level - 1;
            end
            @(negedge rclk);
            ren = 0;
        end
    endtask
    
    // Task to check full status
    task check_full_status;
        input expected_full;
        begin
            #1;
            if (wfull !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull mismatch: expected %0d, got %0d at level %0d", 
                       expected_full, wfull, expected_level); end
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full_status;
        input expected_almost_full;
        begin
            #1;
            if (walmost_full !== expected_almost_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full mismatch: expected %0d, got %0d at level %0d", 
                       expected_almost_full, walmost_full, expected_level); end
            end
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc;
        begin
            repeat (4) @(posedge wclk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_not_full - FIFO should not be full when empty
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 2: below_almost_full - Fill to level 1 (below almost full threshold of 2)
        write_operation();
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 3: almost_full_boundary - Fill to level 2 (exactly at almost full threshold)
        write_operation();
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 4: Continue filling to just below full (level 7)
        repeat (RAM_DEPTH - 2 - 1) begin
            write_operation();
        end
        check_full_status(0);
        check_almost_full_status(1);
        
        // Test 5: fifo_full - Fill to full (level 8)
        write_operation();
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 6: Verify no more writes when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted when FIFO is full"); end
        end
        @(negedge wclk);
        wen = 0;
        
        // Test 7: Verify full deasserts after read
        read_operation();
        wait_cdc();
        
        // Check full is deasserted
        if (wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull still asserted after read"); end
        end
        
        // Test 8: Verify almost full still asserted (level 7 >= 2)
        if (!walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full deasserted too early"); end
        end
        
        // Read more to drop below almost full threshold
        repeat (RAM_DEPTH - ALMOST_FULL_LEVEL) begin
            read_operation();
        end
        wait_cdc();
        
        // Now level = 1, below almost full threshold
        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full still asserted below threshold"); end
        end
        
        // Test 9: Verify can write again after reads
        write_operation();
        check_full_status(0);
        check_almost_full_status(1); // level = 2, at threshold
        
        // Test 10: Fill to full again to verify full re-asserts
        repeat (RAM_DEPTH - expected_level) begin
            write_operation();
        end
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 11: Verify write pointer doesn't wrap when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Write occurred when FIFO full"); end
        end
        @(negedge wclk);
        wen = 0;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_FIFO_LEVELS u_REQ_FIFO_LEVELS();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();

    initial begin
        wait (u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_FIFO_LEVELS.__req_done && u_REQ_WRITE_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
