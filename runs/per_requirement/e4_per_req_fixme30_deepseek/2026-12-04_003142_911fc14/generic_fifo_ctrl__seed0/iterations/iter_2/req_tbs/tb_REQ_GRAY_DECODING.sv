module tb_REQ_GRAY_DECODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    localparam PTR_WIDTH = AWIDTH + 1;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [PTR_WIDTH-1:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [PTR_WIDTH-1:0] mem_raddr;
    
    // Testbench signals
    reg [PTR_WIDTH-1:0] expected_wr_ptr, expected_rd_ptr;
    reg [PTR_WIDTH-1:0] expected_wr_gray, expected_rd_gray;
    integer test_count;
    
    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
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
    
    // Gray to binary conversion function
    function [PTR_WIDTH-1:0] gray_to_bin;
        input [PTR_WIDTH-1:0] gray;
        reg [PTR_WIDTH-1:0] bin;
        integer i;
        begin
            bin = gray;
            for (i = PTR_WIDTH-1; i > 0; i = i - 1) begin
                bin[i-1] = bin[i] ^ bin[i-1];
            end
            gray_to_bin = bin;
        end
    endfunction
    
    // Binary to gray conversion function
    function [PTR_WIDTH-1:0] bin_to_gray;
        input [PTR_WIDTH-1:0] bin;
        begin
            bin_to_gray = (bin >> 1) ^ bin;
        end
    endfunction
    
    // Task to perform a single write operation
    task do_write;
        begin
            // Assert wen before clock edge
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            // Check after DUT has updated its pointer
            if (expected_wr_ptr != mem_waddr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write pointer mismatch after write: expected %0d, got %0d", 
                       expected_wr_ptr, mem_waddr);
            end
        end
    endtask
    
    // Task to perform a single read operation
    task do_read;
        begin
            // Assert ren before clock edge
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
            // Check after DUT has updated its pointer
            if (expected_rd_ptr != mem_raddr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read pointer mismatch after read: expected %0d, got %0d", 
                       expected_rd_ptr, mem_raddr);
            end
        end
    endtask
    
    // Task to check gray decoding for write domain
    task check_write_gray;
        input [PTR_WIDTH-1:0] gray_value;
        input integer test_num;
        reg [PTR_WIDTH-1:0] expected_bin;
        begin
            expected_bin = gray_to_bin(gray_value);
            if (mem_waddr !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write gray decoding test %0d: expected write addr %0d, got %0d", 
                       test_num, expected_bin, mem_waddr);
            end
        end
    endtask
    
    // Task to check gray decoding for read domain
    task check_read_gray;
        input [PTR_WIDTH-1:0] gray_value;
        input integer test_num;
        reg [PTR_WIDTH-1:0] expected_bin;
        begin
            expected_bin = gray_to_bin(gray_value);
            if (mem_raddr !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read gray decoding test %0d: expected read addr %0d, got %0d", 
                       test_num, expected_bin, mem_raddr);
            end
        end
    endtask
    
    // Task to reset the FIFO
    task reset_fifo;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(posedge wclk);
            #1;
            wrst_n = 1;
            @(posedge rclk);
            #1;
            rrst_n = 1;
            repeat (5) @(posedge wclk);
            #1;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        test_count = 0;
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        
        // Reset sequence
        @(posedge wclk);
        #1;
        wrst_n = 1;
        @(posedge rclk);
        #1;
        rrst_n = 1;
        
        // Wait for reset to propagate
        repeat (5) @(posedge wclk);
        #1;
        
        // Test 1: write_gray_zero - Write pointer at 0 after reset
        test_count = test_count + 1;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero test: expected write addr 0, got %0d", mem_waddr);
        end
        check_write_gray(expected_wr_gray, test_count);
        
        // Test 2: write_gray_nonzero - Write 3 items to get non-zero pointer
        test_count = test_count + 1;
        repeat (3) begin
            expected_wr_ptr = expected_wr_ptr + 1;
            do_write;
        end
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        check_write_gray(expected_wr_gray, test_count);
        
        // Test 3: read_gray_zero - Read pointer at 0 after reset
        test_count = test_count + 1;
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero test: expected read addr 0, got %0d", mem_raddr);
        end
        check_read_gray(expected_rd_gray, test_count);
        
        // Test 4: read_gray_nonzero - Write more data, then read 3 items
        test_count = test_count + 1;
        // Write 5 more items (total 8, FIFO full)
        repeat (5) begin
            expected_wr_ptr = expected_wr_ptr + 1;
            do_write;
        end
        // Read 3 items
        repeat (3) begin
            expected_rd_ptr = expected_rd_ptr + 1;
            do_read;
        end
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        check_read_gray(expected_rd_gray, test_count);
        
        // Test 5: write_gray_wrap - Write to wrap around
        test_count = test_count + 1;
        // Read 5 more items to make space (total 8 reads, FIFO empty)
        repeat (5) begin
            expected_rd_ptr = expected_rd_ptr + 1;
            do_read;
        end
        // Now write 8 items to wrap write pointer
        repeat (8) begin
            expected_wr_ptr = expected_wr_ptr + 1;
            do_write;
        end
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        check_write_gray(expected_wr_gray, test_count);
        
        // Test 6: read_gray_wrap - Read to wrap around
        test_count = test_count + 1;
        // Write 8 more items to fill FIFO
        repeat (8) begin
            expected_wr_ptr = expected_wr_ptr + 1;
            do_write;
        end
        // Read 8 items to wrap read pointer
        repeat (8) begin
            expected_rd_ptr = expected_rd_ptr + 1;
            do_read;
        end
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        check_read_gray(expected_rd_gray, test_count);
        
        // Test 7: Test maximum gray value
        test_count = test_count + 1;
        // Write 4 more items to get write pointer to 7 (max for 3-bit)
        repeat (4) begin
            expected_wr_ptr = expected_wr_ptr + 1;
            do_write;
        end
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        check_write_gray(expected_wr_gray, test_count);
        
        // Test 8: Test all gray values for write domain
        // Reset FIFO first
        reset_fifo;
        
        for (int i = 0; i < (1 << PTR_WIDTH); i++) begin
            test_count = test_count + 1;
            expected_wr_ptr = i;
            expected_wr_gray = bin_to_gray(expected_wr_ptr);
            // Write to reach this pointer value
            if (i > 0) begin
                // Read one item first to make space if FIFO is full
                if (wfull) begin
                    expected_rd_ptr = expected_rd_ptr + 1;
                    do_read;
                end
                expected_wr_ptr = i;
                do_write;
            end
            check_write_gray(expected_wr_gray, test_count);
        end
        
        // Test 9: Test all gray values for read domain
        for (int i = 0; i < (1 << PTR_WIDTH); i++) begin
            test_count = test_count + 1;
            expected_rd_ptr = i;
            expected_rd_gray = bin_to_gray(expected_rd_ptr);
            // Read to reach this pointer value
            if (i > 0) begin
                // Write one item first if FIFO is empty
                if (rempty) begin
                    expected_wr_ptr = expected_wr_ptr + 1;
                    do_write;
                end
                expected_rd_ptr = i;
                do_read;
            end
            check_read_gray(expected_rd_gray, test_count);
        end
        
        // Disable further operations
        wen = 0;
        ren = 0;
        
        // Wait for any pending operations to complete
        repeat (10) @(posedge wclk);
        #1;
        
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end
    
endmodule
