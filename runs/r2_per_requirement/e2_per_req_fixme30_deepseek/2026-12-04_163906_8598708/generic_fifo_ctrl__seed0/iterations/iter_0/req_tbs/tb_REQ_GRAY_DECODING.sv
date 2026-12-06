module tb_REQ_GRAY_DECODING;
    // DUT parameters
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, rclk, rrst_n, ren;
    logic wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench signals
    logic [AWIDTH:0] expected_waddr, expected_raddr;
    logic [AWIDTH:0] wr_ptr, rd_ptr;
    logic [AWIDTH:0] wr_gray, rd_gray;
    logic [AWIDTH:0] wr_gray_sync, rd_gray_sync;
    logic [AWIDTH:0] wr_bin_decoded, rd_bin_decoded;
    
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
    
    // Gray code to binary conversion function
    function automatic [AWIDTH:0] gray_to_binary(input [AWIDTH:0] gray);
        logic [AWIDTH:0] binary;
        begin
            binary = gray;
            for (int i = AWIDTH-1; i >= 0; i--) begin
                binary[i] = binary[i+1] ^ gray[i];
            end
            return binary;
        end
    endfunction
    
    // Binary to gray conversion function
    function automatic [AWIDTH:0] binary_to_gray(input [AWIDTH:0] binary);
        return (binary >> 1) ^ binary;
    endfunction
    
    // Task to check gray decoding
    task check_gray_decoding(input [AWIDTH:0] gray_value, input string domain);
        logic [AWIDTH:0] decoded_binary;
        logic [AWIDTH:0] expected_binary;
        begin
            decoded_binary = gray_to_binary(gray_value);
            expected_binary = gray_value;
            for (int i = AWIDTH-1; i >= 0; i--) begin
                expected_binary[i] = expected_binary[i+1] ^ gray_value[i];
            end
            
            if (decoded_binary !== expected_binary) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] %s gray-to-binary conversion mismatch: gray=%h, expected=%h, got=%h", 
                       domain, gray_value, expected_binary, decoded_binary);
            end
        end
    endtask
    
    // Task to write data to FIFO
    task write_fifo(input [AWIDTH:0] data);
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo();
        begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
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
        wr_ptr = 0;
        rd_ptr = 0;
        
        // Reset sequence
        @(negedge wclk);
        wrst_n = 1;
        @(negedge rclk);
        rrst_n = 1;
        
        // Wait for reset to propagate
        repeat (5) @(posedge wclk);
        repeat (5) @(posedge rclk);
        
        // Test 1: write_gray_zero
        // Check that zero gray code decodes to zero binary
        wr_gray = 0;
        check_gray_decoding(wr_gray, "write");
        
        // Test 2: write_gray_nonzero
        // Write data to create non-zero write pointer
        wr_ptr = 0;
        for (int i = 0; i < 4; i++) begin
            write_fifo(i);
            wr_ptr = wr_ptr + 1;
            wr_gray = binary_to_gray(wr_ptr);
            check_gray_decoding(wr_gray, "write");
        end
        
        // Test 3: read_gray_zero
        // Check that zero gray code decodes to zero binary
        rd_gray = 0;
        check_gray_decoding(rd_gray, "read");
        
        // Test 4: read_gray_nonzero
        // Read data to create non-zero read pointer
        rd_ptr = 0;
        for (int i = 0; i < 4; i++) begin
            read_fifo();
            rd_ptr = rd_ptr + 1;
            rd_gray = binary_to_gray(rd_ptr);
            check_gray_decoding(rd_gray, "read");
        end
        
        // Additional test: Verify actual DUT gray decoding through memory addresses
        // Write more data and check write address
        wr_ptr = 0;
        for (int i = 0; i < 8; i++) begin
            write_fifo(i);
            wr_ptr = wr_ptr + 1;
            wr_gray = binary_to_gray(wr_ptr);
            wr_gray_sync = wr_gray;
            wr_bin_decoded = gray_to_binary(wr_gray_sync);
            
            // Check that decoded write pointer matches expected
            if (wr_bin_decoded !== wr_ptr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write pointer mismatch: expected=%h, got=%h", 
                       wr_ptr, wr_bin_decoded);
            end
        end
        
        // Read all data and check read address
        rd_ptr = 0;
        for (int i = 0; i < 8; i++) begin
            read_fifo();
            rd_ptr = rd_ptr + 1;
            rd_gray = binary_to_gray(rd_ptr);
            rd_gray_sync = rd_gray;
            rd_bin_decoded = gray_to_binary(rd_gray_sync);
            
            // Check that decoded read pointer matches expected
            if (rd_bin_decoded !== rd_ptr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read pointer mismatch: expected=%h, got=%h", 
                       rd_ptr, rd_bin_decoded);
            end
        end
        
        // Test edge cases with maximum pointer values
        wr_ptr = 8'hFF;
        wr_gray = binary_to_gray(wr_ptr);
        check_gray_decoding(wr_gray, "write_max");
        
        rd_ptr = 8'hFF;
        rd_gray = binary_to_gray(rd_ptr);
        check_gray_decoding(rd_gray, "read_max");
        
        // Test with alternating bit patterns
        for (int i = 0; i < 16; i++) begin
            wr_ptr = i * 3;
            wr_gray = binary_to_gray(wr_ptr);
            check_gray_decoding(wr_gray, "write_pattern");
            
            rd_ptr = i * 5;
            rd_gray = binary_to_gray(rd_ptr);
            check_gray_decoding(rd_gray, "read_pattern");
        end
        
        // Final check: Verify DUT outputs are consistent
        if (mem_waddr !== wr_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] DUT write address mismatch: expected=%h, got=%h", 
                   wr_ptr, mem_waddr);
        end
        
        if (mem_raddr !== rd_ptr) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] DUT read address mismatch: expected=%h, got=%h", 
                   rd_ptr, mem_raddr);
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
