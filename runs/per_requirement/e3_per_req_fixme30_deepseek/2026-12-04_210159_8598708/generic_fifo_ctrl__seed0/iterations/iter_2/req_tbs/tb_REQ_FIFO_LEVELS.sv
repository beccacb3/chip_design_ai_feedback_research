module tb_REQ_FIFO_LEVELS;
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
    integer test_num = 0;
    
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
    
    // Task to reset both domains
    task reset_dut();
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        repeat (4) @(posedge wclk);
        repeat (4) @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat (4) @(posedge wclk);
        repeat (4) @(posedge rclk);
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc();
        repeat (4) @(posedge wclk);
        repeat (4) @(posedge rclk);
    endtask
    
    // Task to perform write operations
    task write_data(input integer num_writes);
        integer i;
        for (i = 0; i < num_writes; i++) begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to perform read operations
    task read_data(input integer num_reads);
        integer i;
        for (i = 0; i < num_reads; i++) begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
    endtask
    
    // Task to check write level (write domain perspective)
    task check_write_level(input integer expected_level, input string scenario);
        // Check full status
        if (expected_level == RAM_DEPTH) begin
            if (wfull !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected full, got not full", scenario);
            end
        end
        else begin
            if (wfull !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not full, got full", scenario);
            end
        end
        
        // Check almost full status - use > threshold (not >=)
        if (expected_level > ALMOST_FULL_THRESH) begin
            if (walmost_full !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost full, got not almost full", scenario);
            end
        end
        else begin
            if (walmost_full !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost full, got almost full", scenario);
            end
        end
    endtask
    
    // Task to check read level (read domain perspective)
    task check_read_level(input integer expected_level, input string scenario);
        // Check empty status
        if (expected_level == 0) begin
            if (rempty !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected empty, got not empty", scenario);
            end
        end
        else begin
            if (rempty !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not empty, got empty", scenario);
            end
        end
        
        // Check almost empty status - use < threshold (not <=)
        if (expected_level < ALMOST_EMPTY_THRESH) begin
            if (ralmost_empty !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost empty, got not almost empty", scenario);
            end
        end
        else begin
            if (ralmost_empty !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost empty, got almost empty", scenario);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Initialize
        reset_dut();
        
        // Test 1: write_level_zero
        test_num++;
        $display("Test %0d: write_level_zero", test_num);
        check_write_level(0, "write_level_zero");
        
        // Test 2: write_level_nonzero
        test_num++;
        $display("Test %0d: write_level_nonzero", test_num);
        // Write 2 items, level should be 2
        write_data(2);
        wait_cdc();
        check_write_level(2, "write_level_nonzero");
        
        // Test 3: read_level_zero
        test_num++;
        $display("Test %0d: read_level_zero", test_num);
        check_read_level(0, "read_level_zero");
        
        // Test 4: read_level_nonzero
        test_num++;
        $display("Test %0d: read_level_nonzero", test_num);
        // Write 3 more items (total 5), read level should be 5
        write_data(3);
        wait_cdc();
        check_read_level(5, "read_level_nonzero");
        
        // Test 5: write until full
        test_num++;
        $display("Test %0d: write_until_full", test_num);
        write_data(3); // Now 8 items, should be full
        wait_cdc();
        check_write_level(RAM_DEPTH, "write_until_full");
        
        // Test 6: read until empty
        test_num++;
        $display("Test %0d: read_until_empty", test_num);
        read_data(8);
        wait_cdc();
        check_read_level(0, "read_until_empty");
        
        // Test 7: almost full threshold
        test_num++;
        $display("Test %0d: almost_full_threshold", test_num);
        write_data(ALMOST_FULL_THRESH);
        wait_cdc();
        check_write_level(ALMOST_FULL_THRESH, "almost_full_threshold");
        
        // Test 8: almost empty threshold
        test_num++;
        $display("Test %0d: almost_empty_threshold", test_num);
        read_data(ALMOST_FULL_THRESH - ALMOST_EMPTY_THRESH);
        wait_cdc();
        check_read_level(ALMOST_EMPTY_THRESH, "almost_empty_threshold");
        
        // Test 9: verify level calculation with mixed operations
        test_num++;
        $display("Test %0d: mixed_operations", test_num);
        // Write 2 more items (level becomes 3)
        write_data(2);
        // Read 1 item (level becomes 2)
        read_data(1);
        wait_cdc();
        check_write_level(2, "mixed_operations_write");
        check_read_level(2, "mixed_operations_read");
        
        // Test 10: verify level at boundaries
        test_num++;
        $display("Test %0d: boundary_checks", test_num);
        // Write 1 more item (level becomes 3)
        write_data(1);
        wait_cdc();
        check_write_level(3, "boundary_write_3");
        check_read_level(3, "boundary_read_3");
        
        // Test 11: verify level after full
        test_num++;
        $display("Test %0d: full_level_check", test_num);
        // Write until full (need 5 more items to reach 8)
        write_data(5);
        wait_cdc();
        check_write_level(RAM_DEPTH, "full_level_check");
        
        // Test 12: verify level after empty
        test_num++;
        $display("Test %0d: empty_level_check", test_num);
        // Read all items
        read_data(RAM_DEPTH);
        wait_cdc();
        check_read_level(0, "empty_level_check");
        
        // Final check: all tests passed
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Test timeout");
    end
    
endmodule
