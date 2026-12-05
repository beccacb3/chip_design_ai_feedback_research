`timescale 1ns/1ps

module tb_REQ_FIFO_LEVELS;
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
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected write level %0d, got %0d (wr_ptr=%0d, rd_ptr=%0d)", 
                       scenario, expected_level, actual_level, wr_ptr_val, sync_rd_ptr_val);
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
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected read level %0d, got %0d (wr_ptr=%0d, rd_ptr=%0d)", 
                       scenario, expected_level, actual_level, sync_wr_ptr_val, rd_ptr_val);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Simulation timeout");
    end
    
endmodule
