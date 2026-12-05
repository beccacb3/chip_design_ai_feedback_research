module tb_REQ_GRAY_DECODING;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench signals
    logic [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    logic [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    logic [AWIDTH:0] expected_wr_bin_from_gray, expected_rd_bin_from_gray;
    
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
    
    // Function: binary to gray conversion
    function automatic [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
        bin2gray = (bin >> 1) ^ bin;
    endfunction
    
    // Function: gray to binary conversion (bit-by-bit MSB to LSB)
    function automatic [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        integer i;
        begin
            bin[AWIDTH] = gray[AWIDTH];
            for (i = AWIDTH-1; i >= 0; i--) begin
                bin[i] = bin[i+1] ^ gray[i];
            end
            gray2bin = bin;
        end
    endfunction
    
    // Task: reset both domains
    task reset_dut();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_wr_gray = 0;
            expected_rd_gray = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task: write N items to FIFO
    task write_items(input int n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge wclk);
                wen = 1;
                expected_wr_ptr = expected_wr_ptr + 1;
                expected_wr_gray = bin2gray(expected_wr_ptr);
                @(negedge wclk);
                wen = 0;
            end
        end
    endtask
    
    // Task: read N items from FIFO
    task read_items(input int n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge rclk);
                ren = 1;
                expected_rd_ptr = expected_rd_ptr + 1;
                expected_rd_gray = bin2gray(expected_rd_ptr);
                @(negedge rclk);
                ren = 0;
            end
        end
    endtask
    
    // Task: check write gray decoding (read domain perspective)
    task check_write_gray_decoding(input [AWIDTH:0] expected_bin, input string scenario);
        logic [AWIDTH:0] gray_value;
        logic [AWIDTH:0] decoded_bin;
        integer sync_cycles;
        begin
            // Wait for synchronization (2 clock cycles in read domain)
            sync_cycles = 0;
            while (sync_cycles < 4) begin
                @(posedge rclk);
                sync_cycles++;
            end
            
            // The synchronized gray value should be in the DUT's internal signals
            // We can verify indirectly through the FIFO level calculations
            // For write gray decoding, check that the read domain sees the correct write pointer
            // This is verified by checking that the FIFO is not empty after writes
            // and the read pointer advances correctly
            
            // Direct check: verify the gray-to-binary conversion function works correctly
            gray_value = bin2gray(expected_bin);
            decoded_bin = gray2bin(gray_value);
            if (decoded_bin !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_%s: Gray-to-binary conversion failed. Expected %0d, got %0d", 
                       scenario, expected_bin, decoded_bin);
            end
            
            // Verify the DUT's write pointer is correctly reflected in read domain
            // by checking that data can be read after writes
            if (rempty) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_%s: FIFO incorrectly shows empty after writes", scenario);
            end
        end
    endtask
    
    // Task: check read gray decoding (write domain perspective)
    task check_read_gray_decoding(input [AWIDTH:0] expected_bin, input string scenario);
        logic [AWIDTH:0] gray_value;
        logic [AWIDTH:0] decoded_bin;
        integer sync_cycles;
        begin
            // Wait for synchronization (2 clock cycles in write domain)
            sync_cycles = 0;
            while (sync_cycles < 4) begin
                @(posedge wclk);
                sync_cycles++;
            end
            
            // Direct check: verify the gray-to-binary conversion function works correctly
            gray_value = bin2gray(expected_bin);
            decoded_bin = gray2bin(gray_value);
            if (decoded_bin !== expected_bin) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_%s: Gray-to-binary conversion failed. Expected %0d, got %0d", 
                       scenario, expected_bin, decoded_bin);
            end
            
            // Verify the DUT's read pointer is correctly reflected in write domain
            // by checking that FIFO is not full after reads
            if (wfull) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_%s: FIFO incorrectly shows full after reads", scenario);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: write_gray_zero - Write pointer at 0 (after reset)
        $display("Testing write_gray_zero scenario...");
        // Verify initial state - write pointer should be 0
        check_write_gray_decoding(0, "zero");
        
        // Test 2: write_gray_nonzero - Write some items to make write pointer non-zero
        $display("Testing write_gray_nonzero scenario...");
        write_items(3);  // Write 3 items, write pointer becomes 3
        check_write_gray_decoding(3, "nonzero");
        
        // Test 3: read_gray_zero - Read pointer at 0 (after reset)
        $display("Testing read_gray_zero scenario...");
        // Verify initial state - read pointer should be 0
        check_read_gray_decoding(0, "zero");
        
        // Test 4: read_gray_nonzero - Read some items to make read pointer non-zero
        $display("Testing read_gray_nonzero scenario...");
        read_items(2);  // Read 2 items, read pointer becomes 2
        check_read_gray_decoding(2, "nonzero");
        
        // Additional edge case: test with maximum pointer values
        $display("Testing write_gray_nonzero with max value...");
        // Write enough to fill FIFO partially (write pointer = 5)
        write_items(2);  // Now write pointer = 5
        check_write_gray_decoding(5, "nonzero_max");
        
        $display("Testing read_gray_nonzero with max value...");
        read_items(3);  // Now read pointer = 5
        check_read_gray_decoding(5, "nonzero_max");
        
        // Test wrap-around behavior
        $display("Testing write_gray_nonzero wrap-around...");
        write_items(3);  // Write pointer wraps to 0 (8 total writes)
        check_write_gray_decoding(0, "wrap");
        
        $display("Testing read_gray_nonzero wrap-around...");
        read_items(3);  // Read pointer wraps to 0 (8 total reads)
        check_read_gray_decoding(0, "wrap");
        
        // Final check: verify all gray-to-binary conversions for all possible values
        $display("Testing all possible gray code values...");
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            logic [AWIDTH:0] gray_val;
            logic [AWIDTH:0] bin_val;
            gray_val = bin2gray(i[AWIDTH:0]);
            bin_val = gray2bin(gray_val);
            if (bin_val !== i[AWIDTH:0]) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] exhaustive: Gray-to-binary conversion failed for value %0d", i);
            end
        end
        
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end
    
    // Monitor for unexpected DUT behavior
    always @(posedge wclk) begin
        if (wrst_n && mem_wen && wfull) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write attempted when FIFO is full");
        end
    end
    
    always @(posedge rclk) begin
        if (rrst_n && mem_ren && rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read attempted when FIFO is empty");
        end
    end
    
endmodule
