module tb_REQ_GRAY_DECODING;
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
    
    // Testbench signals
    reg [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    reg [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    reg [AWIDTH:0] expected_wr_bin_from_gray, expected_rd_bin_from_gray;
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
    function [AWIDTH:0] gray_to_bin;
        input [AWIDTH:0] gray;
        reg [AWIDTH:0] bin;
        integer i;
        begin
            bin = gray;
            for (i = AWIDTH; i > 0; i = i - 1) begin
                bin[i-1] = bin[i] ^ bin[i-1];
            end
            gray_to_bin = bin;
        end
    endfunction
    
    // Binary to gray conversion function
    function [AWIDTH:0] bin_to_gray;
        input [AWIDTH:0] bin;
        begin
            bin_to_gray = (bin >> 1) ^ bin;
        end
    endfunction
    
    // Task to check gray decoding
    task check_gray_decoding;
        input [AWIDTH:0] gray_value;
        input string domain;
        input integer test_num;
        reg [AWIDTH:0] expected_bin;
        reg [AWIDTH:0] actual_bin;
        begin
            expected_bin = gray_to_bin(gray_value);
            // For write domain, check via write operations
            if (domain == "write") begin
                // Write to FIFO to update write pointer
                @(posedge wclk);
                #1;
                // The write pointer should be at expected_bin
                if (mem_waddr !== expected_bin) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write gray decoding test %0d: expected write addr %0d, got %0d", 
                           test_num, expected_bin, mem_waddr);
                end
            end
            // For read domain, check via read operations
            else if (domain == "read") begin
                @(posedge rclk);
                #1;
                // The read pointer should be at expected_bin
                if (mem_raddr !== expected_bin) begin
                    $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read gray decoding test %0d: expected read addr %0d, got %0d", 
                           test_num, expected_bin, mem_raddr);
                end
            end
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
        
        // Test 1: write_gray_zero - Write pointer at 0
        test_count = test_count + 1;
        expected_wr_ptr = 0;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        // Check that write pointer is 0 after reset
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_zero test: expected write addr 0, got %0d", mem_waddr);
        end
        check_gray_decoding(expected_wr_gray, "write", test_count);
        
        // Test 2: write_gray_nonzero - Write multiple items to get non-zero pointer
        test_count = test_count + 1;
        // Write 3 items to get write pointer to 3
        repeat (3) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
        expected_wr_ptr = 3;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        #1;
        if (mem_waddr !== expected_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_nonzero test: expected write addr %0d, got %0d", 
                   expected_wr_ptr, mem_waddr);
        end
        check_gray_decoding(expected_wr_gray, "write", test_count);
        
        // Test 3: read_gray_zero - Read pointer at 0
        test_count = test_count + 1;
        expected_rd_ptr = 0;
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        // Check that read pointer is 0 after reset
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_zero test: expected read addr 0, got %0d", mem_raddr);
        end
        check_gray_decoding(expected_rd_gray, "read", test_count);
        
        // Test 4: read_gray_nonzero - Read multiple items to get non-zero pointer
        test_count = test_count + 1;
        // First ensure FIFO has data (write 5 more items)
        repeat (5) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
        expected_wr_ptr = 8; // 3 + 5 = 8, wraps to 0 with 3-bit address
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        
        // Read 3 items to get read pointer to 3
        repeat (3) begin
            @(posedge rclk);
            #1;
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
        expected_rd_ptr = 3;
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        #1;
        if (mem_raddr !== expected_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_nonzero test: expected read addr %0d, got %0d", 
                   expected_rd_ptr, mem_raddr);
        end
        check_gray_decoding(expected_rd_gray, "read", test_count);
        
        // Additional test: Test wrap-around for write pointer
        test_count = test_count + 1;
        // Write enough to wrap around (8 more items from current position)
        repeat (8) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
        expected_wr_ptr = 0; // 8 + 8 = 16, wraps to 0
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        #1;
        if (mem_waddr !== expected_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_wrap test: expected write addr %0d, got %0d", 
                   expected_wr_ptr, mem_waddr);
        end
        check_gray_decoding(expected_wr_gray, "write", test_count);
        
        // Additional test: Test wrap-around for read pointer
        test_count = test_count + 1;
        // Read enough to wrap around (8 more items from current position)
        repeat (8) begin
            @(posedge rclk);
            #1;
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
        expected_rd_ptr = 3; // 3 + 8 = 11, wraps to 3
        expected_rd_gray = bin_to_gray(expected_rd_ptr);
        #1;
        if (mem_raddr !== expected_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_wrap test: expected read addr %0d, got %0d", 
                   expected_rd_ptr, mem_raddr);
        end
        check_gray_decoding(expected_rd_gray, "read", test_count);
        
        // Test maximum gray value
        test_count = test_count + 1;
        // Write to get pointer to 7 (max for 3-bit)
        repeat (4) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
        expected_wr_ptr = 7;
        expected_wr_gray = bin_to_gray(expected_wr_ptr);
        #1;
        if (mem_waddr !== expected_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_max test: expected write addr %0d, got %0d", 
                   expected_wr_ptr, mem_waddr);
        end
        check_gray_decoding(expected_wr_gray, "write", test_count);
        
        // Test all gray values for write domain
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            test_count = test_count + 1;
            expected_wr_ptr = i;
            expected_wr_gray = bin_to_gray(expected_wr_ptr);
            // Write to reach this pointer value
            if (i > 0) begin
                repeat (1) begin
                    @(posedge wclk);
                    #1;
                    wen = 1;
                    @(posedge wclk);
                    #1;
                    wen = 0;
                end
            end
            #1;
            if (mem_waddr !== expected_wr_ptr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_all test %0d: expected write addr %0d, got %0d", 
                       i, expected_wr_ptr, mem_waddr);
            end
            check_gray_decoding(expected_wr_gray, "write", test_count);
        end
        
        // Test all gray values for read domain
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            test_count = test_count + 1;
            expected_rd_ptr = i;
            expected_rd_gray = bin_to_gray(expected_rd_ptr);
            // Read to reach this pointer value
            if (i > 0) begin
                repeat (1) begin
                    @(posedge rclk);
                    #1;
                    ren = 1;
                    @(posedge rclk);
                    #1;
                    ren = 0;
                end
            end
            #1;
            if (mem_raddr !== expected_rd_ptr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_all test %0d: expected read addr %0d, got %0d", 
                       i, expected_rd_ptr, mem_raddr);
            end
            check_gray_decoding(expected_rd_gray, "read", test_count);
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
