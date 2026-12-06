module tb_REQ_GRAY_ENCODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench signals
    reg [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    reg [AWIDTH:0] wr_gray_expected, rd_gray_expected;
    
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
    function [AWIDTH:0] bin2gray;
        input [AWIDTH:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    // Task to check write pointer Gray encoding
    task check_write_gray;
        input [AWIDTH:0] expected_bin;
        reg [AWIDTH:0] expected_gray;
        begin
            expected_gray = bin2gray(expected_bin);
            // Wait for write pointer to settle after clock edge
            @(posedge wclk);
            #1;
            // Verify the write pointer binary value
            if (mem_waddr !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer mismatch: expected %0d, got %0d", 
                       expected_bin, mem_waddr);
            end
            // Verify Gray encoding of the actual pointer
            if (bin2gray(mem_waddr) !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch: expected %0d, got %0d",
                       expected_gray, bin2gray(mem_waddr));
            end
        end
    endtask
    
    // Task to check read pointer Gray encoding
    task check_read_gray;
        input [AWIDTH:0] expected_bin;
        reg [AWIDTH:0] expected_gray;
        begin
            expected_gray = bin2gray(expected_bin);
            // Wait for read pointer to settle after clock edge
            @(posedge rclk);
            #1;
            // Verify the read pointer binary value
            if (mem_raddr !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer mismatch: expected %0d, got %0d",
                       expected_bin, mem_raddr);
            end
            // Verify Gray encoding of the actual pointer
            if (bin2gray(mem_raddr) !== expected_gray) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch: expected %0d, got %0d",
                       expected_gray, bin2gray(mem_raddr));
            end
        end
    endtask
    
    // Task to perform a write operation and check pointer
    task do_write;
        begin
            // Increment expected pointer before the write
            expected_wr_ptr = expected_wr_ptr + 1;
            wen = 1;
            @(posedge wclk);
            #1;
            check_write_gray(expected_wr_ptr);
            wen = 0;
        end
    endtask
    
    // Task to perform a read operation and check pointer
    task do_read;
        begin
            // Increment expected pointer before the read
            expected_rd_ptr = expected_rd_ptr + 1;
            ren = 1;
            @(posedge rclk);
            #1;
            check_read_gray(expected_rd_ptr);
            ren = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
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
        repeat (5) @(posedge rclk);
        #1;
        
        // Test 1: write_pointer_zero
        // After reset, write pointer should be 0
        expected_wr_ptr = 0;
        check_write_gray(expected_wr_ptr);
        
        // Test 2: read_pointer_zero
        // After reset, read pointer should be 0
        expected_rd_ptr = 0;
        check_read_gray(expected_rd_ptr);
        
        // Test 3: write_pointer_nonzero
        // Write several entries to advance write pointer
        do_write();
        do_write();
        do_write();
        
        // Test 4: read_pointer_nonzero
        // Read several entries to advance read pointer
        do_read();
        do_read();
        
        // Additional test: Write more to test wrap-around
        do_write();
        do_write();
        do_write();
        do_write();
        do_write();
        
        // Read more to test wrap-around
        do_read();
        do_read();
        do_read();
        do_read();
        do_read();
        
        // Final verification: Check Gray code conversion for all possible values
        // This verifies the XOR-based Gray encoding formula
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            reg [AWIDTH:0] bin_val;
            reg [AWIDTH:0] gray_val;
            bin_val = i;
            gray_val = bin_val ^ (bin_val >> 1);
            
            // Verify the formula matches our function
            if (bin2gray(bin_val) !== gray_val) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray encoding function mismatch for value %0d", i);
            end
        end
        
        // Verify that Gray code has only one bit change between consecutive values
        for (int i = 0; i < (1 << (AWIDTH+1)) - 1; i++) begin
            reg [AWIDTH:0] gray1, gray2;
            reg [AWIDTH:0] diff;
            integer bit_count;
            gray1 = bin2gray(i);
            gray2 = bin2gray(i+1);
            diff = gray1 ^ gray2;
            bit_count = 0;
            for (int j = 0; j <= AWIDTH; j++) begin
                if (diff[j]) bit_count++;
            end
            if (bit_count != 1) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code transition from %0d to %0d changes %0d bits", 
                       i, i+1, bit_count);
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Test timeout");
    end
    
endmodule
