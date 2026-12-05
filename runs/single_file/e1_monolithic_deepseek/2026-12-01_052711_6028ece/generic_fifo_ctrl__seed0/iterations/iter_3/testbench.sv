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

// Testbench variables
int write_count = 0;
int read_count = 0;
logic [AWIDTH:0] expected_waddr = 0;
logic [AWIDTH:0] expected_raddr = 0;
logic [AWIDTH:0] expected_wptr = 0;
logic [AWIDTH:0] expected_rptr = 0;
logic [AWIDTH:0] wptr_gray;
logic [AWIDTH:0] rptr_gray;
logic [AWIDTH:0] wptr_sync;
logic [AWIDTH:0] rptr_sync;
int fifo_level = 0;

// Helper functions
function logic [AWIDTH:0] bin2gray(input logic [AWIDTH:0] bin);
    return (bin >> 1) ^ bin;
endfunction

function logic [AWIDTH:0] gray2bin(input logic [AWIDTH:0] gray);
    logic [AWIDTH:0] bin;
    begin
        bin = gray;
        for (int i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    end
endfunction

// Task to check reset state
task check_reset;
    begin
        @(negedge wclk);
        @(negedge rclk);
        if (wfull !== 0) $fatal(1, "FAIL: wfull not 0 after reset");
        if (walmost_full !== 0) $fatal(1, "FAIL: walmost_full not 0 after reset");
        if (rempty !== 1) $fatal(1, "FAIL: rempty not 1 after reset");
        if (ralmost_empty !== 1) $fatal(1, "FAIL: ralmost_empty not 1 after reset");
        if (mem_wen !== 0) $fatal(1, "FAIL: mem_wen not 0 after reset");
        if (mem_ren !== 0) $fatal(1, "FAIL: mem_ren not 0 after reset");
        if (mem_waddr !== 0) $fatal(1, "FAIL: mem_waddr not 0 after reset");
        if (mem_raddr !== 0) $fatal(1, "FAIL: mem_raddr not 0 after reset");
        $display("Reset check passed");
    end
endtask

// Task to perform write operation
task do_write;
    begin
        // Wait for negedge to set stimulus
        @(negedge wclk);
        // Check pre-write state
        if (mem_waddr !== expected_waddr) $fatal(1, "FAIL: mem_waddr mismatch before write");
        wen = 1;
        // Wait for posedge (DUT samples)
        @(posedge wclk);
        // Wait for negedge to sample settled outputs
        @(negedge wclk);
        if (mem_wen !== 1) $fatal(1, "FAIL: mem_wen not asserted during write");
        // After write, address should point to next location
        if (mem_waddr !== (expected_waddr + 1)) $fatal(1, "FAIL: mem_waddr mismatch after write");
        expected_waddr = expected_waddr + 1;
        expected_wptr = expected_wptr + 1;
        write_count++;
        fifo_level++;
        wen = 0;
    end
endtask

// Task to perform read operation
task do_read;
    begin
        // Wait for negedge to set stimulus
        @(negedge rclk);
        // Check pre-read state
        if (mem_raddr !== expected_raddr) $fatal(1, "FAIL: mem_raddr mismatch before read");
        ren = 1;
        // Wait for posedge (DUT samples)
        @(posedge rclk);
        // Wait for negedge to sample settled outputs
        @(negedge rclk);
        if (mem_ren !== 1) $fatal(1, "FAIL: mem_ren not asserted during read");
        // After read, address should point to next location
        if (mem_raddr !== (expected_raddr + 1)) $fatal(1, "FAIL: mem_raddr mismatch after read");
        expected_raddr = expected_raddr + 1;
        expected_rptr = expected_rptr + 1;
        read_count++;
        fifo_level--;
        ren = 0;
    end
endtask

// Task to check full status
task check_full;
    begin
        // Wait for synchronization through CDC
        repeat (5) @(posedge wclk);
        @(negedge wclk);
        if (wfull !== 1) $fatal(1, "FAIL: wfull not asserted when FIFO full");
        if (mem_wen !== 0) $fatal(1, "FAIL: mem_wen not deasserted when FIFO full");
        // Try to write when full
        wen = 1;
        @(posedge wclk);
        @(negedge wclk);
        if (mem_wen !== 0) $fatal(1, "FAIL: write accepted when FIFO full");
        if (mem_waddr !== expected_waddr) $fatal(1, "FAIL: waddr changed when FIFO full");
        wen = 0;
    end
endtask

// Task to check empty status
task check_empty;
    begin
        // Wait for synchronization through CDC
        repeat (5) @(posedge rclk);
        @(negedge rclk);
        if (rempty !== 1) $fatal(1, "FAIL: rempty not asserted when FIFO empty");
        if (mem_ren !== 0) $fatal(1, "FAIL: mem_ren not deasserted when FIFO empty");
        // Try to read when empty
        ren = 1;
        @(posedge rclk);
        @(negedge rclk);
        if (mem_ren !== 0) $fatal(1, "FAIL: read accepted when FIFO empty");
        if (mem_raddr !== expected_raddr) $fatal(1, "FAIL: raddr changed when FIFO empty");
        ren = 0;
    end
endtask

// Task to check almost full
task check_almost_full;
    begin
        // Wait for synchronization through CDC
        repeat (5) @(posedge wclk);
        @(negedge wclk);
        if (walmost_full !== 1) $fatal(1, "FAIL: walmost_full not asserted");
        if (wfull !== 0) $fatal(1, "FAIL: wfull asserted when almost full");
    end
endtask

// Task to check almost empty
task check_almost_empty;
    begin
        // Wait for synchronization through CDC
        repeat (5) @(posedge rclk);
        @(negedge rclk);
        if (ralmost_empty !== 1) $fatal(1, "FAIL: ralmost_empty not asserted");
        if (rempty !== 0) $fatal(1, "FAIL: rempty asserted when almost empty");
    end
endtask

// Task to check pointer synchronization
task check_pointer_sync;
    begin
        // Wait for synchronization
        repeat (10) @(posedge wclk);
        repeat (10) @(posedge rclk);
        
        // Check write pointer sync in read domain
        wptr_gray = bin2gray(expected_wptr);
        wptr_sync = dut.wr_gray_sync;
        if (wptr_sync !== wptr_gray) $fatal(1, "FAIL: write pointer sync mismatch");
        
        // Check read pointer sync in write domain
        rptr_gray = bin2gray(expected_rptr);
        rptr_sync = dut.rd_gray_sync;
        if (rptr_sync !== rptr_gray) $fatal(1, "FAIL: read pointer sync mismatch");
    end
endtask

// Main test sequence
initial begin
    // Reset sequence
    wrst_n = 0;
    rrst_n = 0;
    repeat (5) @(posedge wclk);
    repeat (5) @(posedge rclk);
    wrst_n = 1;
    rrst_n = 1;
    
    // Check reset state
    check_reset();
    
    // Test 1: Write until almost full
    $display("Test 1: Write until almost full");
    for (int i = 0; i < ALMOST_FULL_THRESH; i++) begin
        do_write();
    end
    check_almost_full();
    
    // Test 2: Write one more to reach full
    $display("Test 2: Write to full");
    do_write();
    check_full();
    
    // Test 3: Read until almost empty
    $display("Test 3: Read until almost empty");
    for (int i = 0; i < (RAM_DEPTH - ALMOST_EMPTY_THRESH - 1); i++) begin
        do_read();
    end
    check_almost_empty();
    
    // Test 4: Read one more to reach empty
    $display("Test 4: Read to empty");
    do_read();
    check_empty();
    
    // Test 5: Write and read simultaneously
    $display("Test 5: Simultaneous write and read");
    for (int i = 0; i < 4; i++) begin
        do_write();
        do_read();
    end
    if (fifo_level !== 0) $fatal(1, "FAIL: FIFO level not 0 after simultaneous ops");
    
    // Test 6: Fill FIFO completely
    $display("Test 6: Fill FIFO completely");
    for (int i = 0; i < RAM_DEPTH; i++) begin
        do_write();
    end
    check_full();
    
    // Test 7: Drain FIFO completely
    $display("Test 7: Drain FIFO completely");
    for (int i = 0; i < RAM_DEPTH; i++) begin
        do_read();
    end
    check_empty();
    
    // Test 8: Check pointer wrap-around
    $display("Test 8: Pointer wrap-around");
    for (int i = 0; i < RAM_DEPTH * 2; i++) begin
        do_write();
        do_read();
    end
    if (expected_waddr !== 0) $fatal(1, "FAIL: Write pointer wrap-around failed");
    if (expected_raddr !== 0) $fatal(1, "FAIL: Read pointer wrap-around failed");
    
    // Test 9: Check pointer synchronization (if CLOCK_CROSSING enabled)
    if (CLOCK_CROSSING) begin
        $display("Test 9: Pointer synchronization");
        // Write some data
        for (int i = 0; i < 4; i++) begin
            do_write();
        end
        // Read some data
        for (int i = 0; i < 2; i++) begin
            do_read();
        end
        check_pointer_sync();
    end
    
    // Test 10: Random operations
    $display("Test 10: Random operations");
    for (int i = 0; i < 50; i++) begin
        if ($urandom_range(1, 0)) begin
            if (!wfull) do_write();
        end else begin
            if (!rempty) do_read();
        end
    end
    
    // Final check: FIFO should be consistent
    if (fifo_level !== (write_count - read_count)) 
        $fatal(1, "FAIL: FIFO level mismatch at end");
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected behavior
always @(posedge wclk) begin
    if (wrst_n && wen && wfull) begin
        $fatal(1, "FAIL: Write attempted when FIFO full");
    end
end

always @(posedge rclk) begin
    if (rrst_n && ren && rempty) begin
        $fatal(1, "FAIL: Read attempted when FIFO empty");
    end
end

endmodule
