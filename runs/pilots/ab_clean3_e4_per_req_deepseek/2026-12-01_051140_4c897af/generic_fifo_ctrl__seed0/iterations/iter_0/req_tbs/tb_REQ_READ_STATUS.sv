module tb_REQ_READ_STATUS;
    // DUT parameters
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
    integer write_count = 0;
    integer read_count = 0;
    integer error_count = 0;
    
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
    task reset_dut();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            write_count = 0;
            read_count = 0;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            repeat (5) @(posedge wclk);
            repeat (5) @(posedge rclk);
        end
    endtask
    
    // Task to write data to FIFO
    task write_fifo(input integer num_writes);
        integer i;
        begin
            for (i = 0; i < num_writes; i = i + 1) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                if (wfull) begin
                    $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO unexpectedly full during write");
                end
                write_count = write_count + 1;
            end
            @(negedge wclk);
            wen = 0;
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo(input integer num_reads);
        integer i;
        begin
            for (i = 0; i < num_reads; i = i + 1) begin
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                if (rempty) begin
                    $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO unexpectedly empty during read");
                end
                read_count = read_count + 1;
            end
            @(negedge rclk);
            ren = 0;
        end
    endtask
    
    // Task to check empty status
    task check_empty(input expected_empty, input string scenario);
        begin
            #1;
            if (rempty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty = %b, expected %b", 
                       scenario, rempty, expected_empty);
            end
        end
    endtask
    
    // Task to check almost empty status
    task check_almost_empty(input expected_almost_empty, input string scenario);
        begin
            #1;
            if (ralmost_empty !== expected_almost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty = %b, expected %b", 
                       scenario, ralmost_empty, expected_almost_empty);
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
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_empty - Check empty and almost empty after reset
        check_empty(1, "fifo_empty");
        check_almost_empty(1, "fifo_empty");
        
        // Test 2: fifo_not_empty - Write data and check empty deasserted
        write_fifo(1);
        // Synchronize read domain
        repeat (10) @(posedge rclk);
        check_empty(0, "fifo_not_empty");
        check_almost_empty(0, "fifo_not_empty");
        
        // Test 3: almost_empty_boundary - Write data to reach almost empty threshold
        // Current level = 1, need to reach threshold (1) from above
        // Write 1 more to make level = 2
        write_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(0, "almost_empty_boundary");
        check_almost_empty(0, "almost_empty_boundary");
        
        // Read 1 to get to level = 1 (threshold)
        read_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(0, "almost_empty_boundary");
        check_almost_empty(1, "almost_empty_boundary");
        
        // Test 4: above_almost_empty - Read to get above threshold
        // Current level = 1, read 1 to get to level = 0
        read_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(1, "above_almost_empty");
        check_almost_empty(1, "above_almost_empty");
        
        // Additional test: Verify empty prevents reads
        // Try to read when empty
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] mem_ren should be 0 when FIFO is empty");
        end
        @(negedge rclk);
        ren = 0;
        
        // Test: Write multiple items and verify almost empty behavior
        reset_dut();
        write_fifo(3);
        repeat (10) @(posedge rclk);
        check_empty(0, "multi_write");
        check_almost_empty(0, "multi_write");
        
        // Read 2 to get to level = 1 (threshold)
        read_fifo(2);
        repeat (10) @(posedge rclk);
        check_empty(0, "multi_read");
        check_almost_empty(1, "multi_read");
        
        // Read 1 more to get to empty
        read_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(1, "final_empty");
        check_almost_empty(1, "final_empty");
        
        // Test: Verify almost empty threshold with different values
        // Write 2 items, read 1 to get to level = 1
        reset_dut();
        write_fifo(2);
        repeat (10) @(posedge rclk);
        read_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(0, "threshold_test");
        check_almost_empty(1, "threshold_test");
        
        // Verify empty prevents further reads
        read_fifo(1);
        repeat (10) @(posedge rclk);
        check_empty(1, "empty_after_read");
        check_almost_empty(1, "empty_after_read");
        
        // Final check: Try to read when empty and verify no data corruption
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] mem_ren should be 0 when FIFO is empty");
        end
        @(negedge rclk);
        ren = 0;
        
        // All tests passed
        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_STATUS] Testbench timeout");
    end
    
endmodule
