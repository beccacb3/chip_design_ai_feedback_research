module tb_REQ_GRAY_ENCODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench signals
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    logic [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    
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
    
    // Function to convert binary to Gray code
    function automatic [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    // Task to check write pointer Gray encoding
    task check_write_gray(input [AWIDTH:0] expected_ptr, input string scenario);
        logic [AWIDTH:0] actual_gray;
        // Wait for write pointer to update
        @(posedge wclk);
        #1;
        // Extract write pointer from mem_waddr (lower bits)
        actual_gray = mem_waddr;
        expected_wr_gray = bin2gray(expected_ptr);
        if (actual_gray !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch in %s: expected %h, got %h", 
                   scenario, expected_wr_gray, actual_gray);
        end
    endtask
    
    // Task to check read pointer Gray encoding
    task check_read_gray(input [AWIDTH:0] expected_ptr, input string scenario);
        logic [AWIDTH:0] actual_gray;
        // Wait for read pointer to update
        @(posedge rclk);
        #1;
        // Extract read pointer from mem_raddr (lower bits)
        actual_gray = mem_raddr;
        expected_rd_gray = bin2gray(expected_ptr);
        if (actual_gray !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch in %s: expected %h, got %h", 
                   scenario, expected_rd_gray, actual_gray);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        wr_ptr = 0;
        rd_ptr = 0;
        
        // Reset sequence
        @(posedge wclk);
        #1;
        wrst_n = 1;
        @(posedge rclk);
        #1;
        rrst_n = 1;
        
        // Test 1: write_pointer_zero
        // After reset, write pointer should be 0
        wr_ptr = 0;
        check_write_gray(wr_ptr, "write_pointer_zero");
        
        // Test 2: write_pointer_nonzero
        // Write several entries to advance write pointer
        repeat (3) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            wr_ptr = wr_ptr + 1;
        end
        // Check write pointer after 3 writes (should be 3)
        check_write_gray(wr_ptr, "write_pointer_nonzero");
        
        // Test 3: read_pointer_zero
        // After reset, read pointer should be 0
        rd_ptr = 0;
        check_read_gray(rd_ptr, "read_pointer_zero");
        
        // Test 4: read_pointer_nonzero
        // Read several entries to advance read pointer
        repeat (2) begin
            @(posedge rclk);
            #1;
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
            rd_ptr = rd_ptr + 1;
        end
        // Check read pointer after 2 reads (should be 2)
        check_read_gray(rd_ptr, "read_pointer_nonzero");
        
        // Additional check: verify Gray code properties for various pointer values
        // Test all possible pointer values for write pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            logic [AWIDTH:0] test_ptr;
            logic [AWIDTH:0] test_gray;
            test_ptr = i[AWIDTH:0];
            test_gray = bin2gray(test_ptr);
            // Verify Gray code property: only one bit changes between consecutive values
            if (i > 0) begin
                logic [AWIDTH:0] prev_gray;
                logic [AWIDTH:0] diff;
                prev_gray = bin2gray((i-1)[AWIDTH:0]);
                diff = prev_gray ^ test_gray;
                if ($countones(diff) != 1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code property violated between %0d and %0d", i-1, i);
                end
            end
        end
        
        // Verify Gray code for read pointer values
        for (int i = 0; i < RAM_DEPTH; i++) begin
            logic [AWIDTH:0] test_ptr;
            logic [AWIDTH:0] test_gray;
            test_ptr = i[AWIDTH:0];
            test_gray = bin2gray(test_ptr);
            // Verify Gray code property: only one bit changes between consecutive values
            if (i > 0) begin
                logic [AWIDTH:0] prev_gray;
                logic [AWIDTH:0] diff;
                prev_gray = bin2gray((i-1)[AWIDTH:0]);
                diff = prev_gray ^ test_gray;
                if ($countones(diff) != 1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code property violated for read pointer between %0d and %0d", i-1, i);
                end
            end
        end
        
        // Verify specific Gray code values
        // 0 -> 0
        if (bin2gray(0) !== 0) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 0 should be 0");
        // 1 -> 1
        if (bin2gray(1) !== 1) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 1 should be 1");
        // 2 -> 3
        if (bin2gray(2) !== 3) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 2 should be 3");
        // 3 -> 2
        if (bin2gray(3) !== 2) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 3 should be 2");
        // 4 -> 6
        if (bin2gray(4) !== 6) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 4 should be 6");
        // 5 -> 7
        if (bin2gray(5) !== 7) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 5 should be 7");
        // 6 -> 5
        if (bin2gray(6) !== 5) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 6 should be 5");
        // 7 -> 4
        if (bin2gray(7) !== 4) 
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code of 7 should be 4");
        
        // Verify that mem_waddr and mem_raddr are indeed Gray coded
        // by checking they match the expected Gray code for current pointers
        @(posedge wclk);
        #1;
        if (mem_waddr !== bin2gray(wr_ptr))
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_waddr does not match Gray code of write pointer");
        
        @(posedge rclk);
        #1;
        if (mem_raddr !== bin2gray(rd_ptr))
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_raddr does not match Gray code of read pointer");
        
        // All checks passed
        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Test timeout");
    end
    
endmodule
