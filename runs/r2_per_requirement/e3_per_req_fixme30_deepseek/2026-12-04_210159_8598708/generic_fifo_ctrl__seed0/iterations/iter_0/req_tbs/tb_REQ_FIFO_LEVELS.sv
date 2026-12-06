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
    integer error_count = 0;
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
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        @(posedge wclk);
        @(posedge rclk);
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
        integer actual_level;
        // Calculate actual level from DUT outputs
        // Write level = wfull ? RAM_DEPTH : (walmost_full ? ALMOST_FULL_THRESH : 0)
        // For more accurate check, we can use mem_waddr and mem_raddr
        // But since we're testing level calculation, we'll check status signals
        if (expected_level == 0) begin
            if (wfull !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not full, got full", scenario);
            end
            if (walmost_full !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost full, got almost full", scenario);
            end
        end
        else if (expected_level == RAM_DEPTH) begin
            if (wfull !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected full, got not full", scenario);
            end
        end
        else if (expected_level >= ALMOST_FULL_THRESH) begin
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
        if (expected_level == 0) begin
            if (rempty !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected empty, got not empty", scenario);
            end
            if (ralmost_empty !== 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost empty, got not almost empty", scenario);
            end
        end
        else if (expected_level <= ALMOST_EMPTY_THRESH) begin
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
        // After reset, write level should be 0
        check_write_level(0, "write_level_zero");
        
        // Test 2: write_level_nonzero
        test_num++;
        $display("Test %0d: write_level_nonzero", test_num);
        // Write 2 items, level should be 2
        write_data(2);
        #10; // Wait for CDC synchronization
        check_write_level(2, "write_level_nonzero");
        
        // Test 3: read_level_zero
        test_num++;
        $display("Test %0d: read_level_zero", test_num);
        // After reset, read level should be 0
        check_read_level(0, "read_level_zero");
        
        // Test 4: read_level_nonzero
        test_num++;
        $display("Test %0d: read_level_nonzero", test_num);
        // Write 3 more items (total 5), read level should be 5
        write_data(3);
        #10; // Wait for CDC synchronization
        check_read_level(5, "read_level_nonzero");
        
        // Additional verification: write until full
        test_num++;
        $display("Test %0d: write_until_full", test_num);
        write_data(3); // Now 8 items, should be full
        #10;
        check_write_level(RAM_DEPTH, "write_until_full");
        
        // Read until empty
        test_num++;
        $display("Test %0d: read_until_empty", test_num);
        read_data(8);
        #10;
        check_read_level(0, "read_until_empty");
        
        // Test almost full threshold
        test_num++;
        $display("Test %0d: almost_full_threshold", test_num);
        write_data(ALMOST_FULL_THRESH);
        #10;
        check_write_level(ALMOST_FULL_THRESH, "almost_full_threshold");
        
        // Test almost empty threshold
        test_num++;
        $display("Test %0d: almost_empty_threshold", test_num);
        read_data(ALMOST_FULL_THRESH - ALMOST_EMPTY_THRESH);
        #10;
        check_read_level(ALMOST_EMPTY_THRESH, "almost_empty_threshold");
        
        // Final check: all tests passed
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Test timeout");
    end
    
endmodule
