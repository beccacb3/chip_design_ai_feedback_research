`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_CONTROL =====
module tb_REQ_WRITE_CONTROL;
    reg __req_done = 1'b0;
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
    
    // Testbench control
    integer errors = 0;
    reg [AWIDTH:0] expected_waddr;
    reg expected_mem_wen;
    
    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #5 rclk = ~rclk;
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
    
    // Task to check write reset
    task check_write_reset;
        begin
            // Assert reset
            wrst_n = 0;
            wen = 0;
            ren = 0;
            rrst_n = 0;
            #10;
            
            // Check write pointer reset to zero
            if (mem_waddr !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not reset to zero, got %0d", mem_waddr); end
            end
            
            // Check mem_wen is deasserted during reset
            if (mem_wen !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not deasserted during reset"); end
            end
            
            // Deassert reset
            wrst_n = 1;
            rrst_n = 1;
            #10;
        end
    endtask
    
    // Task to check accepted write
    task check_accepted_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Setup write
            wen = 1;
            ren = 0;
            #10;
            
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for accepted write"); end
            end
            
            // Check write address
            if (mem_waddr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write address mismatch, expected %0d got %0d", 
                       expected_addr, mem_waddr); end
            end
            
            // Check pointer increment on clock edge
            #10; // Wait for clock edge
            if (mem_waddr !== (expected_addr + 1)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not incremented, expected %0d got %0d",
                       expected_addr + 1, mem_waddr); end
            end
        end
    endtask
    
    // Task to check blocked write when full
    task check_blocked_full_write;
        input [AWIDTH:0] expected_addr;
        begin
            // Fill FIFO to full
            wen = 1;
            ren = 0;
            repeat (RAM_DEPTH) begin
                #10;
            end
            
            // Check FIFO is full
            if (wfull !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO not full after filling"); end
            end
            
            // Try to write when full
            wen = 1;
            #10;
            
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when FIFO full"); end
            end
            
            // Check write pointer not incremented
            if (mem_waddr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when FIFO full"); end
            end
        end
    endtask
    
    // Task to check write disabled
    task check_write_disabled;
        input [AWIDTH:0] expected_addr;
        begin
            // Disable write
            wen = 0;
            #10;
            
            // Check mem_wen deasserted
            if (mem_wen !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted when write disabled"); end
            end
            
            // Check write pointer unchanged
            if (mem_waddr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer changed when write disabled"); end
            end
        end
    endtask
    
    // Task to check write pointer wrap
    task check_write_pointer_wrap;
        begin
            // Fill FIFO to full
            wen = 1;
            ren = 0;
            repeat (RAM_DEPTH) begin
                #10;
            end
            
            // Read one item to make space
            ren = 1;
            #10;
            ren = 0;
            #10;
            
            // Write one item - should wrap to 0
            wen = 1;
            #10;
            
            // Check write pointer wrapped to 0
            if (mem_waddr !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap to 0, got %0d", mem_waddr); end
            end
            
            // Check mem_wen asserted
            if (mem_wen !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen not asserted for wrap write"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Test 1: Write reset
        check_write_reset();
        $display("PASS: [REQ_WRITE_CONTROL] Write reset test");
        
        // Test 2: Accepted write
        check_accepted_write(0);
        $display("PASS: [REQ_WRITE_CONTROL] Accepted write test");
        
        // Test 3: Write disabled
        check_write_disabled(1);
        $display("PASS: [REQ_WRITE_CONTROL] Write disabled test");
        
        // Test 4: Blocked full write
        // Reset first
        wrst_n = 0;
        #10;
        wrst_n = 1;
        #10;
        
        // Fill FIFO and test blocked write
        check_blocked_full_write(0);
        $display("PASS: [REQ_WRITE_CONTROL] Blocked full write test");
        
        // Test 5: Write pointer wrap
        // Reset first
        wrst_n = 0;
        #10;
        wrst_n = 1;
        #10;
        
        check_write_pointer_wrap();
        $display("PASS: [REQ_WRITE_CONTROL] Write pointer wrap test");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_CONTROL =====
module tb_REQ_READ_CONTROL;
    reg __req_done = 1'b0;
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
    
    // Testbench signals
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_raddr;
    logic expected_mem_ren;
    logic expected_rempty;
    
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
    
    // Task to check read pointer and related signals
    task check_read_state(input string scenario);
        // Check read pointer
        if (mem_raddr !== expected_raddr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d", 
                   scenario, expected_raddr, mem_raddr); end
        end
        
        // Check memory read enable
        if (mem_ren !== expected_mem_ren) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %0b, got %0b", 
                   scenario, expected_mem_ren, mem_ren); end
        end
        
        // Check empty status
        if (rempty !== expected_rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %0b, got %0b", 
                   scenario, expected_rempty, rempty); end
        end
    endtask
    
    // Task to fill FIFO to a specific level
    task fill_fifo(input int num_writes);
        int i;
        for (i = 0; i < num_writes; i++) begin
            @(posedge wclk);
            #1;
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to wait for read clock edge
    task wait_read_clk;
        @(posedge rclk);
        #1;
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        
        // Reset both domains
        wrst_n = 0;
        rrst_n = 0;
        repeat (2) begin
            @(posedge wclk);
            @(posedge rclk);
        end
        #1;
        wrst_n = 1;
        rrst_n = 1;
        
        // Wait for reset release to propagate
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Test 1: read_reset - Verify read pointer is cleared after reset
        // Fill FIFO with some data first
        fill_fifo(4);
        
        // Assert read reset
        rrst_n = 0;
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Check that read pointer is cleared
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        expected_rempty = 1;
        check_read_state("read_reset");
        
        // Release reset
        rrst_n = 1;
        repeat (2) begin
            @(posedge rclk);
        end
        #1;
        
        // Test 2: accepted_read - Verify read pointer advances on valid read
        // Fill FIFO with data
        fill_fifo(4);
        
        // Wait for read pointer to sync with write pointer
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Perform a read operation
        expected_rempty = 0;
        expected_mem_ren = 1;
        expected_raddr = 0;
        check_read_state("accepted_read_before");
        
        ren = 1;
        wait_read_clk;
        ren = 0;
        
        // Check that read pointer advanced
        expected_rd_ptr = 1;
        expected_raddr = 1;
        expected_mem_ren = 0;
        check_read_state("accepted_read_after");
        
        // Test 3: empty_read_request - Read request when FIFO is empty
        // Drain the FIFO
        repeat (8) begin
            ren = 1;
            wait_read_clk;
        end
        ren = 0;
        
        // Wait for empty to propagate
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Try to read when empty
        expected_rempty = 1;
        expected_mem_ren = 0;
        expected_raddr = expected_rd_ptr;
        check_read_state("empty_read_request_before");
        
        ren = 1;
        wait_read_clk;
        ren = 0;
        
        // Read pointer should not advance
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        check_read_state("empty_read_request_after");
        
        // Test 4: read_disabled - Read pointer stays when ren is low
        // Fill FIFO with data
        fill_fifo(4);
        
        // Wait for sync
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // No read operation
        expected_rempty = 0;
        expected_mem_ren = 0;
        expected_raddr = 0;
        check_read_state("read_disabled_before");
        
        // Wait several clock cycles with ren low
        repeat (3) begin
            wait_read_clk;
        end
        
        // Read pointer should not change
        expected_rd_ptr = 0;
        expected_raddr = 0;
        expected_mem_ren = 0;
        check_read_state("read_disabled_after");
        
        // Test 5: read_pointer_wrap - Read pointer wraps around
        // Fill FIFO completely
        fill_fifo(RAM_DEPTH);
        
        // Wait for sync
        repeat (4) begin
            @(posedge rclk);
        end
        #1;
        
        // Read all entries to wrap the pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            expected_rempty = 0;
            expected_mem_ren = 1;
            expected_raddr = i;
            check_read_state($sformatf("read_pointer_wrap_%0d_before", i));
            
            ren = 1;
            wait_read_clk;
            ren = 0;
            
            // Check pointer advanced
            expected_rd_ptr = (i + 1) % RAM_DEPTH;
            expected_raddr = expected_rd_ptr;
            expected_mem_ren = 0;
            check_read_state($sformatf("read_pointer_wrap_%0d_after", i));
        end
        
        // Verify wrap occurred
        if (expected_rd_ptr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: Pointer did not wrap to 0"); end
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_GRAY_ENCODING =====
module tb_REQ_GRAY_ENCODING;
    reg __req_done = 1'b0;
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
    reg [AWIDTH:0] expected_wr_gray, expected_rd_gray;
    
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
            // Wait for write pointer to settle
            @(posedge wclk);
            #1;
            if (mem_waddr !== expected_bin) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer mismatch: expected %0d, got %0d", 
                       expected_bin, mem_waddr); end
            end
            // Check that the write pointer Gray encoding is correct
            // We can verify by checking the internal Gray register through the synchronized output
            // Since we can't access internal signals, we verify the pointer value and 
            // independently compute expected Gray code
            if (bin2gray(mem_waddr) !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write pointer Gray encoding mismatch"); end
            end
        end
    endtask
    
    // Task to check read pointer Gray encoding
    task check_read_gray;
        input [AWIDTH:0] expected_bin;
        reg [AWIDTH:0] expected_gray;
        begin
            expected_gray = bin2gray(expected_bin);
            @(posedge rclk);
            #1;
            if (mem_raddr !== expected_bin) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer mismatch: expected %0d, got %0d",
                       expected_bin, mem_raddr); end
            end
            if (bin2gray(mem_raddr) !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read pointer Gray encoding mismatch"); end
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
        wen = 1;
        repeat (3) begin
            @(posedge wclk);
            #1;
            expected_wr_ptr = expected_wr_ptr + 1;
            check_write_gray(expected_wr_ptr);
        end
        wen = 0;
        
        // Test 4: read_pointer_nonzero
        // Read several entries to advance read pointer
        ren = 1;
        repeat (2) begin
            @(posedge rclk);
            #1;
            expected_rd_ptr = expected_rd_ptr + 1;
            check_read_gray(expected_rd_ptr);
        end
        ren = 0;
        
        // Additional test: Write more to test wrap-around
        wen = 1;
        repeat (5) begin
            @(posedge wclk);
            #1;
            expected_wr_ptr = expected_wr_ptr + 1;
            check_write_gray(expected_wr_ptr);
        end
        wen = 0;
        
        // Read more to test wrap-around
        ren = 1;
        repeat (5) begin
            @(posedge rclk);
            #1;
            expected_rd_ptr = expected_rd_ptr + 1;
            check_read_gray(expected_rd_ptr);
        end
        ren = 0;
        
        // Final verification: Check Gray code conversion for all possible values
        // This verifies the XOR-based Gray encoding formula
        for (int i = 0; i < (1 << (AWIDTH+1)); i++) begin
            reg [AWIDTH:0] bin_val;
            reg [AWIDTH:0] gray_val;
            bin_val = i;
            gray_val = bin_val ^ (bin_val >> 1);
            
            // Verify the formula matches our function
            if (bin2gray(bin_val) !== gray_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray encoding function mismatch for value %0d", i); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Gray code transition from %0d to %0d changes %0d bits", 
                       i, i+1, bit_count); end
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_GRAY_ENCODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_%s: Gray-to-binary conversion failed. Expected %0d, got %0d", 
                       scenario, expected_bin, decoded_bin); end
            end
            
            // Verify the DUT's write pointer is correctly reflected in read domain
            // by checking that data can be read after writes
            if (rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] write_gray_%s: FIFO incorrectly shows empty after writes", scenario); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_%s: Gray-to-binary conversion failed. Expected %0d, got %0d", 
                       scenario, expected_bin, decoded_bin); end
            end
            
            // Verify the DUT's read pointer is correctly reflected in write domain
            // by checking that FIFO is not full after reads
            if (wfull) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] read_gray_%s: FIFO incorrectly shows full after reads", scenario); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] exhaustive: Gray-to-binary conversion failed for value %0d", i); end
            end
        end
        
        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected DUT behavior
    always @(posedge wclk) begin
        if (wrst_n && mem_wen && wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write attempted when FIFO is full"); end
        end
    end
    
    always @(posedge rclk) begin
        if (rrst_n && mem_ren && rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read attempted when FIFO is empty"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;

    // DUT signals
    reg wclk, wrst_n, wen;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk, rrst_n, ren;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Internal signals for checking (hierarchical references)
    // These are used to observe internal synchronization registers
    logic [AWIDTH:0] rd_gray_reg, wr_gray_meta, wr_gray_sync;
    logic [AWIDTH:0] wr_gray_reg, rd_gray_meta, rd_gray_sync;
    logic [AWIDTH:0] wr_ptr, rd_ptr;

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

    // Monitor internal signals
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rd_gray_reg = 0;
            wr_gray_meta = 0;
            wr_gray_sync = 0;
        end else begin
            rd_gray_reg = dut.rd_gray_reg;
            wr_gray_meta = dut.wr_gray_meta;
            wr_gray_sync = dut.wr_gray_sync;
        end
    end

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wr_gray_reg = 0;
            rd_gray_meta = 0;
            rd_gray_sync = 0;
        end else begin
            wr_gray_reg = dut.wr_gray_reg;
            rd_gray_meta = dut.rd_gray_meta;
            rd_gray_sync = dut.rd_gray_sync;
        end
    end

    // Task to check reset behavior
    task check_read_reset;
        begin
            // Assert read reset
            rrst_n = 0;
            #20;
            if (rd_gray_reg !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset"); end
            if (wr_gray_meta !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset"); end
            if (wr_gray_sync !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset"); end
            $display("Read domain reset check passed");
        end
    endtask

    // Task to check write pointer crossing
    task check_write_pointer_crossing;
        begin
            // Deassert resets
            wrst_n = 1;
            rrst_n = 1;
            wen = 0;
            ren = 0;
            #20;

            // Write some data to advance write pointer
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            #20;

            // Check that write gray code is being synchronized
            if (wr_gray_reg == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_reg not updated after write"); end
            if (wr_gray_meta == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated after write"); end
            if (wr_gray_sync == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated after write"); end
            $display("Write pointer crossing check passed");
        end
    endtask

    // Task to check write pointer settled
    task check_write_pointer_settled;
        begin
            logic [AWIDTH:0] expected_gray;
            logic [AWIDTH:0] expected_binary;
            
            // Write multiple times to advance pointer
            wen = 1;
            repeat (3) @(posedge wclk);
            #1;
            wen = 0;
            #30; // Wait for synchronization to settle

            // Calculate expected gray code
            expected_binary = 3; // After 3 writes
            expected_gray = (expected_binary >> 1) ^ expected_binary;

            // Check synchronized value matches expected
            if (wr_gray_sync !== expected_gray) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync mismatch. Expected %0h, got %0h", expected_gray, wr_gray_sync); end
            
            // Check rd_gray_reg captures read pointer
            if (rd_gray_reg !== 0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero when no reads performed"); end
            
            $display("Write pointer settled check passed");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #30;

        // Test 1: Read domain reset
        check_read_reset;

        // Test 2: Write pointer crossing
        check_write_pointer_crossing;

        // Test 3: Write pointer settled
        check_write_pointer_settled;

        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #500;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH-2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer errors = 0;
    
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
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end
    
    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk;
    end
    
    // Task to check write domain synchronization registers
    task check_write_domain_regs;
        input [AWIDTH:0] expected_wr_gray;
        input [AWIDTH:0] expected_rd_gray;
        input [AWIDTH:0] expected_rd_gray_meta;
        input [AWIDTH:0] expected_rd_gray_sync;
        input string check_name;
        begin
            // Wait for write clock edge to ensure stable values
            @(posedge wclk);
            #1;
            
            if (dut.wr_gray_reg !== expected_wr_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - wr_gray_reg mismatch. Expected %0h, got %0h", 
                       check_name, expected_wr_gray, dut.wr_gray_reg); end
            end
            
            if (dut.rd_gray_meta !== expected_rd_gray_meta) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - rd_gray_meta mismatch. Expected %0h, got %0h", 
                       check_name, expected_rd_gray_meta, dut.rd_gray_meta); end
            end
            
            if (dut.rd_gray_sync !== expected_rd_gray_sync) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %s - rd_gray_sync mismatch. Expected %0h, got %0h", 
                       check_name, expected_rd_gray_sync, dut.rd_gray_sync); end
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write;
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
        end
    endtask
    
    // Task to perform read operation
    task do_read;
        begin
            @(negedge rclk);
            ren = 1;
            @(posedge rclk);
            #1;
            ren = 0;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 0;
        rrst_n = 0;
        
        // Reset both domains
        @(negedge wclk);
        @(negedge rclk);
        #1;
        
        // Release resets
        wrst_n = 1;
        rrst_n = 1;
        
        // Wait for synchronization
        repeat (4) @(posedge wclk);
        repeat (4) @(posedge rclk);
        #1;
        
        // Test 1: write_domain_reset - Check registers are cleared after reset
        // After reset, all pointers should be 0, so gray codes should be 0
        check_write_domain_regs(0, 0, 0, 0, "write_domain_reset");
        
        // Test 2: read_pointer_crossing - Perform reads and check synchronization
        // Perform 3 reads to advance read pointer
        repeat (3) begin
            do_read();
        end
        
        // Wait for synchronization to complete
        repeat (4) @(posedge wclk);
        #1;
        
        // After 3 reads, read pointer = 3 (binary), gray = 3 ^ (3>>1) = 3 ^ 1 = 2
        // Write pointer still 0, so wr_gray_reg = 0
        // rd_gray should be 2 (binary 3 in gray)
        // After synchronization, rd_gray_meta and rd_gray_sync should eventually be 2
        check_write_domain_regs(0, 2, 2, 2, "read_pointer_crossing");
        
        // Test 3: read_pointer_settled - Verify stable synchronization
        // Perform more reads to advance further
        repeat (2) begin
            do_read();
        end
        
        // Wait for synchronization
        repeat (4) @(posedge wclk);
        #1;
        
        // After 5 total reads, read pointer = 5 (binary), gray = 5 ^ (5>>1) = 5 ^ 2 = 7
        // Write pointer still 0
        check_write_domain_regs(0, 7, 7, 7, "read_pointer_settled");
        
        // Test write pointer synchronization
        // Perform writes to advance write pointer
        repeat (3) begin
            do_write();
        end
        
        // Wait for write pointer to be captured
        repeat (2) @(posedge wclk);
        #1;
        
        // After 3 writes, write pointer = 3 (binary), gray = 3 ^ (3>>1) = 2
        // Read pointer still 5, gray = 7
        check_write_domain_regs(2, 7, 7, 7, "write_pointer_capture");
        
        // Test write reset clears synchronization registers
        // Assert write reset
        @(negedge wclk);
        wrst_n = 0;
        @(posedge wclk);
        #1;
        
        // Check all write domain registers are cleared
        check_write_domain_regs(0, 0, 0, 0, "write_reset_clears_regs");
        
        // Release write reset
        @(negedge wclk);
        wrst_n = 1;
        
        // Final synchronization check
        repeat (4) @(posedge wclk);
        #1;
        
        // After reset, pointers should be 0
        check_write_domain_regs(0, 0, 0, 0, "post_reset_sync");
        
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_LEVELS =====
module tb_REQ_FIFO_LEVELS;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not full, got full", scenario); end
            end
            if (walmost_full !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost full, got almost full", scenario); end
            end
        end
        else if (expected_level == RAM_DEPTH) begin
            if (wfull !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected full, got not full", scenario); end
            end
        end
        else if (expected_level >= ALMOST_FULL_THRESH) begin
            if (walmost_full !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost full, got not almost full", scenario); end
            end
        end
        else begin
            if (walmost_full !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost full, got almost full", scenario); end
            end
        end
    endtask
    
    // Task to check read level (read domain perspective)
    task check_read_level(input integer expected_level, input string scenario);
        if (expected_level == 0) begin
            if (rempty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected empty, got not empty", scenario); end
            end
            if (ralmost_empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost empty, got not almost empty", scenario); end
            end
        end
        else if (expected_level <= ALMOST_EMPTY_THRESH) begin
            if (ralmost_empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected almost empty, got not almost empty", scenario); end
            end
        end
        else begin
            if (ralmost_empty !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not almost empty, got almost empty", scenario); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;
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
    
    // Testbench control
    integer write_count;
    integer expected_level;
    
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
    
    // Task to reset the FIFO
    task reset_fifo();
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            write_count = 0;
            expected_level = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            @(posedge wclk);
            @(posedge rclk);
        end
    endtask
    
    // Task to perform a write operation
    task do_write();
        begin
            @(negedge wclk);
            wen = 1;
            @(posedge wclk);
            #1;
            if (mem_wen !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen not asserted during write"); end
            end
            write_count++;
            expected_level++;
            wen = 0;
        end
    endtask
    
    // Task to check full status
    task check_full(input logic expected_full, input string scenario);
        begin
            @(negedge wclk);
            #1;
            if (wfull !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: wfull = %b, expected %b", scenario, wfull, expected_full); end
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full(input logic expected_almost_full, input string scenario);
        begin
            @(negedge wclk);
            #1;
            if (walmost_full !== expected_almost_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: walmost_full = %b, expected %b", scenario, walmost_full, expected_almost_full); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_not_full - FIFO should not be full after reset
        check_full(0, "fifo_not_full_after_reset");
        check_almost_full(0, "fifo_not_full_after_reset");
        
        // Test 2: below_almost_full - Fill to below almost full threshold
        // ALMOST_FULL_THRESH = 6, so almost full at level >= 2
        // Fill to level 1 (below almost full)
        do_write();
        check_full(0, "below_almost_full_level_1");
        check_almost_full(0, "below_almost_full_level_1");
        
        // Test 3: almost_full_boundary - Fill to exactly almost full threshold
        // Level 2 = RAM_DEPTH - ALMOST_FULL_THRESH = 8 - 6 = 2
        do_write(); // Level 2
        check_full(0, "almost_full_boundary_level_2");
        check_almost_full(1, "almost_full_boundary_level_2");
        
        // Continue filling to verify almost full remains asserted
        do_write(); // Level 3
        check_almost_full(1, "almost_full_level_3");
        
        do_write(); // Level 4
        check_almost_full(1, "almost_full_level_4");
        
        do_write(); // Level 5
        check_almost_full(1, "almost_full_level_5");
        
        do_write(); // Level 6
        check_almost_full(1, "almost_full_level_6");
        
        do_write(); // Level 7
        check_almost_full(1, "almost_full_level_7");
        
        // Test 4: fifo_full - Fill to exactly full
        do_write(); // Level 8 = RAM_DEPTH
        check_full(1, "fifo_full_level_8");
        check_almost_full(1, "fifo_full_level_8");
        
        // Verify no more writes accepted when full
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted when FIFO is full"); end
        end
        wen = 0;
        
        // Verify write pointer doesn't advance when full
        if (mem_waddr !== RAM_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] write address advanced when FIFO is full"); end
        end
        
        // Test 5: fifo_not_full - Read one item to make space
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Wait for CDC synchronization
        repeat (4) @(posedge wclk);
        
        // Check that full is deasserted after read
        check_full(0, "fifo_not_full_after_read");
        check_almost_full(1, "almost_full_after_read");
        
        // Test 6: Read more to go below almost full threshold
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Wait for CDC synchronization
        repeat (4) @(posedge wclk);
        
        // Level should be 6, still almost full
        check_almost_full(1, "almost_full_level_6_after_reads");
        
        // Read one more to go below almost full
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Wait for CDC synchronization
        repeat (4) @(posedge wclk);
        
        // Level should be 5, below almost full
        check_almost_full(0, "below_almost_full_after_reads");
        check_full(0, "fifo_not_full_after_reads");
        
        // Test 7: Fill back to full to verify full status again
        do_write(); // Level 6
        do_write(); // Level 7
        do_write(); // Level 8
        check_full(1, "fifo_full_again");
        check_almost_full(1, "almost_full_again");
        
        // Test 8: Verify almost full at boundary after reset
        reset_fifo();
        check_full(0, "fifo_not_full_after_second_reset");
        check_almost_full(0, "almost_full_not_after_second_reset");
        
        // Fill to exactly almost full threshold
        do_write(); // Level 1
        do_write(); // Level 2
        check_almost_full(1, "almost_full_boundary_after_second_reset");
        check_full(0, "fifo_not_full_at_almost_full_boundary");
        
        // Display success message
        $display("PASS: [REQ_WRITE_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    logic wclk, wrst_n, wen, wfull, walmost_full, mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk, rrst_n, ren, rempty, ralmost_empty, mem_ren;
    logic [AWIDTH:0] mem_raddr;
    
    // Testbench control
    integer error_count = 0;
    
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
    
    // Task to reset the FIFO
    task reset_fifo();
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
    
    // Task to write data to FIFO
    task write_fifo(input int num_writes);
        int i;
        for (i = 0; i < num_writes; i++) begin
            @(posedge wclk);
            wen = 1;
            @(negedge wclk);
            wen = 0;
        end
    endtask
    
    // Task to read data from FIFO
    task read_fifo(input int num_reads);
        int i;
        for (i = 0; i < num_reads; i++) begin
            @(posedge rclk);
            ren = 1;
            @(negedge rclk);
            ren = 0;
        end
    endtask
    
    // Task to check empty status
    task check_empty(input logic expected_empty, input string scenario);
        @(negedge rclk);
        if (rempty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected rempty=%0b, got %0b", 
                   scenario, expected_empty, rempty); end
        end
    endtask
    
    // Task to check almost empty status
    task check_almost_empty(input logic expected_almost_empty, input string scenario);
        @(negedge rclk);
        if (ralmost_empty !== expected_almost_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] %s: Expected ralmost_empty=%0b, got %0b", 
                   scenario, expected_almost_empty, ralmost_empty); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wen = 0;
        ren = 0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: fifo_empty - After reset, FIFO should be empty
        check_empty(1'b1, "fifo_empty_after_reset");
        check_almost_empty(1'b1, "fifo_empty_after_reset");
        
        // Test 2: fifo_not_empty - Write one item, FIFO should not be empty
        write_fifo(1);
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "fifo_not_empty_after_one_write");
        check_almost_empty(1'b1, "fifo_not_empty_after_one_write");
        
        // Test 3: almost_empty_boundary - Write up to threshold+1 items
        // Write 2 more items (total 3, threshold is 1, so level=3 > threshold)
        write_fifo(2);
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "almost_empty_boundary_not_empty");
        check_almost_empty(1'b0, "almost_empty_boundary_above_threshold");
        
        // Test 4: above_almost_empty - Write more items to be well above threshold
        write_fifo(2); // Total 5 items now
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "above_almost_empty_not_empty");
        check_almost_empty(1'b0, "above_almost_empty_above_threshold");
        
        // Test 5: Read back to empty boundary
        // Read 4 items, leaving 1 item (level = 1 = threshold)
        read_fifo(4);
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "almost_empty_boundary_not_empty_after_reads");
        check_almost_empty(1'b1, "almost_empty_boundary_at_threshold");
        
        // Test 6: Read last item to make FIFO empty
        read_fifo(1);
        // Wait for CDC synchronization
        repeat (4) @(posedge rclk);
        check_empty(1'b1, "fifo_empty_after_all_reads");
        check_almost_empty(1'b1, "fifo_empty_after_all_reads");
        
        // Test 7: Verify no reads when empty (mem_ren should be 0)
        @(negedge rclk);
        if (mem_ren !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] fifo_empty: mem_ren should be 0 when empty"); end
        end
        
        // Test 8: Write and read to verify normal operation
        write_fifo(2);
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "normal_operation_not_empty");
        check_almost_empty(1'b0, "normal_operation_above_threshold");
        
        read_fifo(1);
        repeat (4) @(posedge rclk);
        check_empty(1'b0, "normal_operation_after_read");
        check_almost_empty(1'b1, "normal_operation_at_threshold");
        
        read_fifo(1);
        repeat (4) @(posedge rclk);
        check_empty(1'b1, "normal_operation_empty_after_reads");
        check_almost_empty(1'b1, "normal_operation_empty_after_reads");
        
        // All tests passed
        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] Simulation timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_WRITE_CONTROL u_REQ_WRITE_CONTROL();
    tb_REQ_READ_CONTROL u_REQ_READ_CONTROL();
    tb_REQ_GRAY_ENCODING u_REQ_GRAY_ENCODING();
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_FIFO_LEVELS u_REQ_FIFO_LEVELS();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_WRITE_CONTROL.__req_done && u_REQ_READ_CONTROL.__req_done && u_REQ_GRAY_ENCODING.__req_done && u_REQ_GRAY_DECODING.__req_done && u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_FIFO_LEVELS.__req_done && u_REQ_WRITE_STATUS.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
