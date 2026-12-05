module tb_REQ_READ_STATUS;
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
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty should be 1 when FIFO is empty, got %b", scenario, rempty);
            end
            if (ralmost_empty !== 1) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 1 when FIFO is empty, got %b", scenario, ralmost_empty);
            end
        end
    endtask
    
    // Task to check not empty status
    task automatic check_not_empty(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (rempty !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty should be 0 when FIFO is not empty, got %b", scenario, rempty);
            end
        end
    endtask
    
    // Task to check almost empty boundary
    task automatic check_almost_empty_boundary(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (ralmost_empty !== 1) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 1 at threshold %0d, got %b", scenario, ALMOST_EMPTY_THRESH, ralmost_empty);
            end
        end
    endtask
    
    // Task to check above almost empty
    task automatic check_above_almost_empty(input string scenario);
        begin
            @(posedge rclk);
            #1;
            if (ralmost_empty !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty should be 0 above threshold %0d, got %b", scenario, ALMOST_EMPTY_THRESH, ralmost_empty);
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
        $finish;
    end
    
    // Monitor for unexpected conditions
    always @(posedge rclk) begin
        #1;
        if (rrst_n && ren && rempty) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] Read attempted when FIFO is empty");
        end
    end
    
endmodule
