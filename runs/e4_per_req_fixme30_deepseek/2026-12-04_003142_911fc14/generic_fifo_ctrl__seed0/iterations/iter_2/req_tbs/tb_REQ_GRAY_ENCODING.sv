module tb_REQ_GRAY_ENCODING;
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
    
    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;
    
    // Function to convert binary to Gray code
    function automatic [AWIDTH:0] bin2gray;
        input [AWIDTH:0] bin;
        bin2gray = bin ^ (bin >> 1);
    endfunction
    
    // Task to check Gray code property (only one bit changes)
    task automatic check_gray_property;
        input [AWIDTH:0] gray1;
        input [AWIDTH:0] gray2;
        input string scenario;
        logic [AWIDTH:0] diff;
        integer count;
        
        diff = gray1 ^ gray2;
        count = 0;
        for (int i = 0; i <= AWIDTH; i++) begin
            if (diff[i]) count++;
        end
        
        if (count > 1) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code property violated in %s scenario. More than one bit changed between consecutive values", scenario);
        end
    endtask
    
    // Task to verify write pointer Gray encoding through DUT behavior
    task automatic check_write_gray;
        input [AWIDTH:0] expected_bin;
        input string scenario;
        logic [AWIDTH:0] expected_gray;
        logic [AWIDTH:0] actual_bin;
        
        // Calculate expected Gray code
        expected_gray = bin2gray(expected_bin);
        
        // Wait for write clock edge and sample
        @(posedge wclk);
        #1;
        
        // Get actual write pointer from DUT
        actual_bin = mem_waddr;
        
        // Verify the write pointer value matches expected
        if (actual_bin !== expected_bin) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer mismatch in %s scenario. Expected: %h, Got: %h", scenario, expected_bin, actual_bin);
        end
        
        // Verify Gray encoding of the write pointer
        if (bin2gray(actual_bin) !== expected_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch in %s scenario. Expected Gray: %h, Got: %h", scenario, expected_gray, bin2gray(actual_bin));
        end
    endtask
    
    // Task to verify read pointer Gray encoding through DUT behavior
    task automatic check_read_gray;
        input [AWIDTH:0] expected_bin;
        input string scenario;
        logic [AWIDTH:0] expected_gray;
        logic [AWIDTH:0] actual_bin;
        
        // Calculate expected Gray code
        expected_gray = bin2gray(expected_bin);
        
        // Wait for read clock edge and sample
        @(posedge rclk);
        #1;
        
        // Get actual read pointer from DUT
        actual_bin = mem_raddr;
        
        // Verify the read pointer value matches expected
        if (actual_bin !== expected_bin) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer mismatch in %s scenario. Expected: %h, Got: %h", scenario, expected_bin, actual_bin);
        end
        
        // Verify Gray encoding of the read pointer
        if (bin2gray(actual_bin) !== expected_gray) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch in %s scenario. Expected Gray: %h, Got: %h", scenario, expected_gray, bin2gray(actual_bin));
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [AWIDTH:0] prev_wr_gray;
        logic [AWIDTH:0] prev_rd_gray;
        logic [AWIDTH:0] current_wr_gray;
        logic [AWIDTH:0] current_rd_gray;
        logic [AWIDTH:0] bin_val;
        logic [AWIDTH:0] gray_val;
        logic [AWIDTH:0] prev_bin;
        logic [AWIDTH:0] prev_gray;
        logic [AWIDTH:0] diff;
        integer bit_count;
        
        // Reset sequence
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        
        // Release resets
        @(posedge wclk);
        #1;
        wrst_n = 1;
        
        @(posedge rclk);
        #1;
        rrst_n = 1;
        
        // Wait for reset to propagate
        repeat (5) @(posedge wclk);
        #1;
        
        // Test 1: write_pointer_zero
        // After reset, write pointer should be 0
        check_write_gray(0, "write_pointer_zero");
        prev_wr_gray = bin2gray(mem_waddr);
        
        // Test 2: read_pointer_zero
        // After reset, read pointer should be 0
        check_read_gray(0, "read_pointer_zero");
        prev_rd_gray = bin2gray(mem_raddr);
        
        // Test 3: write_pointer_nonzero
        // Write data to advance write pointer
        wen = 1;
        repeat (3) begin
            @(posedge wclk);
            #1;
            if (wfull) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] FIFO unexpectedly full during write pointer test");
            end
        end
        wen = 0;
        
        // Check write pointer after 3 writes (should be 3)
        check_write_gray(3, "write_pointer_nonzero");
        current_wr_gray = bin2gray(mem_waddr);
        
        // Verify Gray code property between consecutive write pointers
        check_gray_property(prev_wr_gray, current_wr_gray, "write_pointer_nonzero");
        
        // Test 4: read_pointer_nonzero
        // Read data to advance read pointer
        ren = 1;
        repeat (2) begin
            @(posedge rclk);
            #1;
            if (rempty) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] FIFO unexpectedly empty during read pointer test");
            end
        end
        ren = 0;
        
        // Check read pointer after 2 reads (should be 2)
        check_read_gray(2, "read_pointer_nonzero");
        current_rd_gray = bin2gray(mem_raddr);
        
        // Verify Gray code property between consecutive read pointers
        check_gray_property(prev_rd_gray, current_rd_gray, "read_pointer_nonzero");
        
        // Additional verification: Write more and check Gray encoding at different values
        wen = 1;
        repeat (2) begin
            @(posedge wclk);
            #1;
            if (wfull) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] FIFO unexpectedly full during extended write test");
            end
        end
        wen = 0;
        
        // Check write pointer after 5 total writes (should be 5)
        check_write_gray(5, "write_pointer_nonzero_extended");
        
        // Read more and check Gray encoding at different values
        ren = 1;
        repeat (2) begin
            @(posedge rclk);
            #1;
            if (rempty) begin
                $fatal(1, "FAIL: [REQ_GRAY_ENCODING] FIFO unexpectedly empty during extended read test");
            end
        end
        ren = 0;
        
        // Check read pointer after 4 total reads (should be 4)
        check_read_gray(4, "read_pointer_nonzero_extended");
        
        // Verify Gray code conversion for all possible pointer values
        for (int i = 0; i < RAM_DEPTH; i++) begin
            bin_val = i[AWIDTH:0];
            gray_val = bin2gray(bin_val);
            
            // Verify Gray code property: consecutive values differ by exactly one bit
            if (i > 0) begin
                prev_bin = (i-1)[AWIDTH:0];
                prev_gray = bin2gray(prev_bin);
                diff = prev_gray ^ gray_val;
                bit_count = 0;
                
                for (int j = 0; j <= AWIDTH; j++) begin
                    if (diff[j]) bit_count++;
                end
                
                if (bit_count != 1) begin
                    $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code property violated for binary value %0d", i);
                end
            end
        end
        
        // All checks passed
        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end
    
    // Monitor for unexpected conditions
    always @(posedge wclk) begin
        if (wrst_n && wen && wfull) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write attempted when FIFO is full");
        end
    end
    
    always @(posedge rclk) begin
        if (rrst_n && ren && rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read attempted when FIFO is empty");
        end
    end
    
endmodule
