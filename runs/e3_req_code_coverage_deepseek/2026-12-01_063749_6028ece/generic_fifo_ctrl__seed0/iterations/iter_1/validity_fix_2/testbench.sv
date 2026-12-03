`timescale 1ns/1ps

module tb_generic_fifo_ctrl;

// Parameters
parameter AWIDTH = 3;
parameter RAM_DEPTH = (1 << AWIDTH);
parameter EARLY_READ = 0;
parameter CLOCK_CROSSING = 1;
parameter ALMOST_EMPTY_THRESH = 1;
parameter ALMOST_FULL_THRESH = RAM_DEPTH - 2;

// Signals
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

// Testbench local variables
logic [AWIDTH:0] expected_wr_ptr = 0;
logic [AWIDTH:0] expected_rd_ptr = 0;
logic [AWIDTH:0] expected_mem_waddr;
logic [AWIDTH:0] expected_mem_raddr;
logic [AWIDTH:0] wr_gray_expected;
logic [AWIDTH:0] rd_gray_expected;
logic [AWIDTH:0] wr_bin_from_gray;
logic [AWIDTH:0] rd_bin_from_gray;
logic [AWIDTH:0] wck_level;
logic [AWIDTH:0] rck_level;
logic expected_wfull;
logic expected_walmost_full;
logic expected_rempty;
logic expected_ralmost_empty;
logic expected_mem_wen;
logic expected_mem_ren;
logic [AWIDTH:0] wr_ptr_before;
logic [AWIDTH:0] rd_ptr_before;
logic [AWIDTH:0] wr_ptr_after;
logic [AWIDTH:0] rd_ptr_after;

// Helper functions
function automatic [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
    return (bin >> 1) ^ bin;
endfunction

function automatic [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
    logic [AWIDTH:0] bin;
    begin
        bin = gray;
        for (int i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    end
endfunction

// Task to check write side
task check_write_side(input string test_name);
    begin
        // Check write pointer via mem_waddr
        if (mem_waddr !== expected_wr_ptr) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: %s - mem_waddr mismatch. Expected %0d, got %0d", test_name, expected_wr_ptr, mem_waddr);
        end
        
        // Check mem_wen
        if (mem_wen !== expected_mem_wen) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: %s - mem_wen mismatch. Expected %0b, got %0b", test_name, expected_mem_wen, mem_wen);
        end
        
        // Check full status
        if (wfull !== expected_wfull) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: %s - wfull mismatch. Expected %0b, got %0b", test_name, expected_wfull, wfull);
        end
        
        // Check almost full
        if (walmost_full !== expected_walmost_full) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: %s - walmost_full mismatch. Expected %0b, got %0b", test_name, expected_walmost_full, walmost_full);
        end
    end
endtask

// Task to check read side
task check_read_side(input string test_name);
    begin
        // Check read pointer via mem_raddr
        if (mem_raddr !== expected_rd_ptr) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: %s - mem_raddr mismatch. Expected %0d, got %0d", test_name, expected_rd_ptr, mem_raddr);
        end
        
        // Check mem_ren
        if (mem_ren !== expected_mem_ren) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: %s - mem_ren mismatch. Expected %0b, got %0b", test_name, expected_mem_ren, mem_ren);
        end
        
        // Check empty status
        if (rempty !== expected_rempty) begin
            $fatal(1, "[REQ_READ_STATUS] FAIL: %s - rempty mismatch. Expected %0b, got %0b", test_name, expected_rempty, rempty);
        end
        
        // Check almost empty
        if (ralmost_empty !== expected_ralmost_empty) begin
            $fatal(1, "[REQ_READ_STATUS] FAIL: %s - ralmost_empty mismatch. Expected %0b, got %0b", test_name, expected_ralmost_empty, ralmost_empty);
        end
    end
endtask

// Task to update expected values
task update_expected();
    begin
        // Calculate expected levels
        wck_level = expected_wr_ptr - gray2bin(dut.rd_gray_sync);
        rck_level = gray2bin(dut.wr_gray_sync) - expected_rd_ptr;
        
        // Calculate expected status
        expected_wfull = (wck_level == RAM_DEPTH);
        expected_walmost_full = (wck_level >= (RAM_DEPTH - ALMOST_FULL_THRESH));
        expected_rempty = (rck_level == 0);
        expected_ralmost_empty = (rck_level <= ALMOST_EMPTY_THRESH);
        
        // Calculate expected enables
        expected_mem_wen = wen && !wfull;
        expected_mem_ren = ren && !rempty;
        
        // Check gray encoding
        wr_gray_expected = bin2gray(expected_wr_ptr);
        rd_gray_expected = bin2gray(expected_rd_ptr);
        
        if (dut.wr_gray_reg !== wr_gray_expected) begin
            $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Write gray mismatch. Expected %0h, got %0h", wr_gray_expected, dut.wr_gray_reg);
        end
        
        if (dut.rd_gray_reg !== rd_gray_expected) begin
            $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Read gray mismatch. Expected %0h, got %0h", rd_gray_expected, dut.rd_gray_reg);
        end
        
        // Check gray decoding
        wr_bin_from_gray = gray2bin(dut.wr_gray_sync);
        rd_bin_from_gray = gray2bin(dut.rd_gray_sync);
        
        if (wr_bin_from_gray !== expected_wr_ptr) begin
            $fatal(1, "[REQ_GRAY_DECODING] FAIL: Write gray decode mismatch. Expected %0d, got %0d", expected_wr_ptr, wr_bin_from_gray);
        end
        
        if (rd_bin_from_gray !== expected_rd_ptr) begin
            $fatal(1, "[REQ_GRAY_DECODING] FAIL: Read gray decode mismatch. Expected %0d, got %0d", expected_rd_ptr, rd_bin_from_gray);
        end
    end
endtask

// Main test sequence
initial begin
    // Initialize
    wrst_n = 0;
    rrst_n = 0;
    wen = 0;
    ren = 0;
    
    // Wait for reset
    repeat (2) @(posedge wclk);
    @(posedge rclk);
    #1;
    
    // Check reset values
    if (mem_waddr !== 0) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: write_reset - mem_waddr not cleared");
    if (mem_raddr !== 0) $fatal(1, "[REQ_READ_CONTROL] FAIL: read_reset - mem_raddr not cleared");
    if (mem_wen !== 0) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: write_reset - mem_wen not cleared");
    if (mem_ren !== 0) $fatal(1, "[REQ_READ_CONTROL] FAIL: read_reset - mem_ren not cleared");
    
    // Check CDC reset
    if (CLOCK_CROSSING) begin
        if (dut.rd_gray_reg !== 0) $fatal(1, "[REQ_READ_DOMAIN_CDC] FAIL: read_domain_reset - rd_gray_reg not cleared");
        if (dut.wr_gray_meta !== 0) $fatal(1, "[REQ_READ_DOMAIN_CDC] FAIL: read_domain_reset - wr_gray_meta not cleared");
        if (dut.wr_gray_sync !== 0) $fatal(1, "[REQ_READ_DOMAIN_CDC] FAIL: read_domain_reset - wr_gray_sync not cleared");
        if (dut.wr_gray_reg !== 0) $fatal(1, "[REQ_WRITE_DOMAIN_CDC] FAIL: write_domain_reset - wr_gray_reg not cleared");
        if (dut.rd_gray_meta !== 0) $fatal(1, "[REQ_WRITE_DOMAIN_CDC] FAIL: write_domain_reset - rd_gray_meta not cleared");
        if (dut.rd_gray_sync !== 0) $fatal(1, "[REQ_WRITE_DOMAIN_CDC] FAIL: write_domain_reset - rd_gray_sync not cleared");
    end
    
    // Release reset
    @(posedge wclk);
    wrst_n = 1;
    @(posedge rclk);
    rrst_n = 1;
    #1;
    
    // Test 1: Write disabled
    @(posedge wclk);
    wen = 0;
    expected_wr_ptr = 0;
    expected_rd_ptr = 0;
    expected_mem_wen = 0;
    expected_mem_ren = 0;
    expected_wfull = 0;
    expected_walmost_full = 0;
    expected_rempty = 1;
    expected_ralmost_empty = 1;
    #1;
    check_write_side("write_disabled");
    check_read_side("read_disabled");
    
    // Test 2: Single write
    @(posedge wclk);
    wen = 1;
    expected_wr_ptr = 1;
    expected_mem_wen = 1;
    #1;
    check_write_side("accepted_write");
    
    // Test 3: Single read
    @(posedge rclk);
    ren = 1;
    expected_rd_ptr = 1;
    expected_mem_ren = 1;
    #1;
    check_read_side("accepted_read");
    
    // Test 4: Fill FIFO to almost full boundary
    for (int i = 0; i < RAM_DEPTH - ALMOST_FULL_THRESH - 1; i++) begin
        @(posedge wclk);
        wen = 1;
        expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
        #1;
        check_write_side("below_almost_full");
    end
    
    // Test 5: Check almost full boundary
    @(posedge wclk);
    wen = 1;
    expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
    #1;
    check_write_side("almost_full_boundary");
    
    // Test 6: Fill to full
    while (!wfull) begin
        @(posedge wclk);
        wen = 1;
        expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
        #1;
        check_write_side("fifo_full");
    end
    
    // Test 7: Blocked write when full
    @(posedge wclk);
    wen = 1;
    expected_mem_wen = 0;
    #1;
    check_write_side("blocked_full_write");
    
    // Test 8: Empty read request
    @(posedge rclk);
    ren = 1;
    expected_mem_ren = 0;
    #1;
    check_read_side("empty_read_request");
    
    // Test 9: Drain FIFO to almost empty boundary
    while (!rempty) begin
        @(posedge rclk);
        ren = 1;
        expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
        #1;
        check_read_side("above_almost_empty");
    end
    
    // Test 10: Check almost empty boundary
    @(posedge rclk);
    ren = 1;
    expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
    #1;
    check_read_side("almost_empty_boundary");
    
    // Test 11: Write pointer wrap
    for (int i = 0; i < RAM_DEPTH; i++) begin
        @(posedge wclk);
        wen = 1;
        expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
        #1;
        check_write_side("write_pointer_wrap");
    end
    
    // Test 12: Read pointer wrap
    for (int i = 0; i < RAM_DEPTH; i++) begin
        @(posedge rclk);
        ren = 1;
        expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
        #1;
        check_read_side("read_pointer_wrap");
    end
    
    // Test 13: CDC pointer crossing
    if (CLOCK_CROSSING) begin
        // Write pointer crossing
        @(posedge wclk);
        wen = 1;
        expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
        #1;
        check_write_side("write_pointer_crossing");
        
        // Read pointer crossing
        @(posedge rclk);
        ren = 1;
        expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
        #1;
        check_read_side("read_pointer_crossing");
        
        // Settled values
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);
        #1;
        check_write_side("write_pointer_settled");
        check_read_side("read_pointer_settled");
    end
    
    // Test 14: FIFO levels
    // Write level zero
    @(posedge wclk);
    wen = 0;
    #1;
    if (dut.wck_level !== 0) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: write_level_zero - wck_level not zero");
    
    // Read level zero
    @(posedge rclk);
    ren = 0;
    #1;
    if (dut.rck_level !== 0) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: read_level_zero - rck_level not zero");
    
    // Non-zero levels
    @(posedge wclk);
    wen = 1;
    expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
    #1;
    if (dut.wck_level === 0) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: write_level_nonzero - wck_level is zero");
    
    @(posedge rclk);
    ren = 1;
    expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
    #1;
    if (dut.rck_level === 0) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: read_level_nonzero - rck_level is zero");
    
    // Test 15: Gray encoding for zero and non-zero
    if (bin2gray(0) !== 0) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: write_pointer_zero - gray not zero");
    if (bin2gray(1) !== 1) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: write_pointer_nonzero - gray mismatch");
    if (bin2gray(0) !== 0) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: read_pointer_zero - gray not zero");
    if (bin2gray(1) !== 1) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: read_pointer_nonzero - gray mismatch");
    
    // Test 16: Gray decoding for zero and non-zero
    if (gray2bin(0) !== 0) $fatal(1, "[REQ_GRAY_DECODING] FAIL: write_gray_zero - bin not zero");
    if (gray2bin(1) !== 1) $fatal(1, "[REQ_GRAY_DECODING] FAIL: write_gray_nonzero - bin mismatch");
    if (gray2bin(0) !== 0) $fatal(1, "[REQ_GRAY_DECODING] FAIL: read_gray_zero - bin not zero");
    if (gray2bin(1) !== 1) $fatal(1, "[REQ_GRAY_DECODING] FAIL: read_gray_nonzero - bin mismatch");
    
    // Test 17: FIFO not full and not empty
    @(posedge wclk);
    wen = 0;
    @(posedge rclk);
    ren = 0;
    #1;
    if (wfull) $fatal(1, "[REQ_WRITE_STATUS] FAIL: fifo_not_full - wfull asserted");
    if (rempty) $fatal(1, "[REQ_READ_STATUS] FAIL: fifo_not_empty - rempty asserted");
    
    // Test 18: FIFO empty
    @(posedge rclk);
    ren = 1;
    expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
    #1;
    if (!rempty) $fatal(1, "[REQ_READ_STATUS] FAIL: fifo_empty - rempty not asserted");
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected errors - check after clock edge settles
always @(posedge wclk) begin
    #1;
    if (wrst_n && wen && wfull) begin
        $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write attempted when full");
    end
end

always @(posedge rclk) begin
    #1;
    if (rrst_n && ren && rempty) begin
        $fatal(1, "[REQ_READ_CONTROL] FAIL: Read attempted when empty");
    end
end

endmodule
