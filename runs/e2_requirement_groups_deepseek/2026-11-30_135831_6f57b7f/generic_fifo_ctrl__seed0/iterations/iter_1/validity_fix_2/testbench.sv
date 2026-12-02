module tb_generic_fifo_ctrl;

// Parameters matching DUT defaults
localparam AWIDTH = 3;
localparam RAM_DEPTH = (1 << AWIDTH);
localparam EARLY_READ = 0;
localparam CLOCK_CROSSING = 1;
localparam ALMOST_EMPTY_THRESH = 1;
localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
localparam PTR_WIDTH = AWIDTH + 1;
localparam PTR_MAX = (1 << PTR_WIDTH) - 1;

// DUT signals
logic wclk, wrst_n, wen, rclk, rrst_n, ren;
logic wfull, walmost_full, mem_wen;
logic [AWIDTH:0] mem_waddr;
logic rempty, ralmost_empty, mem_ren;
logic [AWIDTH:0] mem_raddr;

// Testbench control
integer test_num = 0;

// Clock generation
initial wclk = 0;
always #5 wclk = ~wclk;

initial rclk = 0;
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

// Task to check a condition
task check(input logic condition, input string message);
begin
    if (!condition) begin
        $display("FAIL: %s", message);
        $fatal(1, "FAIL: %s", message);
    end
end
endtask

// Task to wait for write clock edge
task wait_wclk;
begin
    @(posedge wclk);
    #1;
end
endtask

// Task to wait for read clock edge
task wait_rclk;
begin
    @(posedge rclk);
    #1;
end
endtask

// Task to perform write reset
task do_write_reset;
begin
    wrst_n = 0;
    repeat(2) wait_wclk;
    wrst_n = 1;
    wait_wclk;
end
endtask

// Task to perform read reset
task do_read_reset;
begin
    rrst_n = 0;
    repeat(2) wait_rclk;
    rrst_n = 1;
    wait_rclk;
end
endtask

// Task to write data (returns 1 if write accepted)
task write_data(output logic success);
begin
    success = 0;
    if (!wfull) begin
        wen = 1;
        wait_wclk;
        if (mem_wen) begin
            success = 1;
        end
        wen = 0;
    end
end
endtask

// Task to read data (returns 1 if read accepted)
task read_data(output logic success);
begin
    success = 0;
    if (!rempty) begin
        ren = 1;
        wait_rclk;
        if (mem_ren) begin
            success = 1;
        end
        ren = 0;
    end
end
endtask

// Task to fill FIFO to a specific level
task fill_fifo(input integer level, output integer actual_writes);
begin
    integer i;
    logic success;
    actual_writes = 0;
    for (i = 0; i < level; i++) begin
        write_data(success);
        if (success) begin
            actual_writes++;
        end
    end
end
endtask

// Task to drain FIFO to a specific level
task drain_fifo(input integer level, output integer actual_reads);
begin
    integer i;
    logic success;
    actual_reads = 0;
    for (i = 0; i < level; i++) begin
        read_data(success);
        if (success) begin
            actual_reads++;
        end
    end
end
endtask

// Task to synchronize CDC
task sync_cdc;
begin
    repeat(4) wait_wclk;
    repeat(4) wait_rclk;
end
endtask

// Test 1: [REQ_WRITE_CONTROL] Write reset clears write pointer
task test_write_reset;
begin
    test_num++;
    $display("Test %0d: Write reset", test_num);
    
    do_write_reset();
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer not cleared on reset");
    check(mem_wen == 0, "[REQ_WRITE_CONTROL] mem_wen should be 0 after reset");
end
endtask

// Test 2: [REQ_WRITE_CONTROL] Accepted write increments pointer
task test_accepted_write;
begin
    logic success;
    test_num++;
    $display("Test %0d: Accepted write", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Write one item
    write_data(success);
    check(success == 1, "[REQ_WRITE_CONTROL] Write should be accepted");
    check(mem_waddr == 1, "[REQ_WRITE_CONTROL] Write pointer not incremented after accepted write");
end
endtask

// Test 3: [REQ_WRITE_CONTROL] Blocked write when full
task test_blocked_full_write;
begin
    integer actual_writes;
    logic success;
    test_num++;
    $display("Test %0d: Blocked write when full", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Fill FIFO to full
    fill_fifo(RAM_DEPTH, actual_writes);
    sync_cdc();
    check(wfull == 1, "[REQ_WRITE_CONTROL] FIFO should be full");
    check(actual_writes == RAM_DEPTH, "[REQ_WRITE_CONTROL] Should have written RAM_DEPTH items");
    
    // Try to write when full
    write_data(success);
    check(success == 0, "[REQ_WRITE_CONTROL] Write should be blocked when full");
    check(mem_waddr == RAM_DEPTH, "[REQ_WRITE_CONTROL] Write pointer should not change when full");
    check(mem_wen == 0, "[REQ_WRITE_CONTROL] mem_wen should be 0 when full");
end
endtask

// Test 4: [REQ_WRITE_CONTROL] Write disabled
task test_write_disabled;
begin
    test_num++;
    $display("Test %0d: Write disabled", test_num);
    
    do_write_reset();
    do_read_reset();
    
    wen = 0;
    wait_wclk;
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer should not change when disabled");
    check(mem_wen == 0, "[REQ_WRITE_CONTROL] mem_wen should be 0 when disabled");
end
endtask

// Test 5: [REQ_WRITE_CONTROL] Write pointer wrap
task test_write_pointer_wrap;
begin
    integer actual_writes, actual_reads;
    logic success;
    test_num++;
    $display("Test %0d: Write pointer wrap", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Fill FIFO completely (write pointer goes to RAM_DEPTH)
    fill_fifo(RAM_DEPTH, actual_writes);
    sync_cdc();
    check(actual_writes == RAM_DEPTH, "[REQ_WRITE_CONTROL] Should have written RAM_DEPTH items");
    check(mem_waddr == RAM_DEPTH, "[REQ_WRITE_CONTROL] Write pointer should be at RAM_DEPTH");
    
    // Read all items to allow more writes
    drain_fifo(RAM_DEPTH, actual_reads);
    sync_cdc();
    check(actual_reads == RAM_DEPTH, "[REQ_WRITE_CONTROL] Should have read RAM_DEPTH items");
    
    // Write enough items to cause wrap: need to go from RAM_DEPTH to PTR_MAX+1
    // PTR_MAX = 15, so need 8 more writes to reach 16 (wraps to 0)
    fill_fifo(PTR_MAX - RAM_DEPTH + 1, actual_writes);
    sync_cdc();
    check(actual_writes == PTR_MAX - RAM_DEPTH + 1, "[REQ_WRITE_CONTROL] Should have written enough to wrap");
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer should wrap to 0");
    
    // Write 2 more items to reach 2
    fill_fifo(2, actual_writes);
    sync_cdc();
    check(actual_writes == 2, "[REQ_WRITE_CONTROL] Should have written 2 more items");
    check(mem_waddr == 2, "[REQ_WRITE_CONTROL] Write pointer should be 2 after wrap");
end
endtask

// Test 6: [REQ_READ_CONTROL] Read reset clears read pointer
task test_read_reset;
begin
    test_num++;
    $display("Test %0d: Read reset", test_num);
    
    do_read_reset();
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer not cleared on reset");
    check(mem_ren == 0, "[REQ_READ_CONTROL] mem_ren should be 0 after reset");
end
endtask

// Test 7: [REQ_READ_CONTROL] Accepted read increments pointer
task test_accepted_read;
begin
    logic success;
    test_num++;
    $display("Test %0d: Accepted read", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Write one item first
    write_data(success);
    sync_cdc();
    
    // Read it
    read_data(success);
    check(success == 1, "[REQ_READ_CONTROL] Read should be accepted");
    check(mem_raddr == 1, "[REQ_READ_CONTROL] Read pointer not incremented after accepted read");
end
endtask

// Test 8: [REQ_READ_CONTROL] Empty read request
task test_empty_read_request;
begin
    logic success;
    test_num++;
    $display("Test %0d: Empty read request", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Try to read when empty
    read_data(success);
    check(success == 0, "[REQ_READ_CONTROL] Read should be blocked when empty");
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer should not change when empty");
    check(mem_ren == 0, "[REQ_READ_CONTROL] mem_ren should be 0 when empty");
end
endtask

// Test 9: [REQ_READ_CONTROL] Read disabled
task test_read_disabled;
begin
    test_num++;
    $display("Test %0d: Read disabled", test_num);
    
    do_write_reset();
    do_read_reset();
    
    ren = 0;
    wait_rclk;
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer should not change when disabled");
    check(mem_ren == 0, "[REQ_READ_CONTROL] mem_ren should be 0 when disabled");
end
endtask

// Test 10: [REQ_READ_CONTROL] Read pointer wrap
task test_read_pointer_wrap;
begin
    integer actual_writes, actual_reads;
    logic success;
    test_num++;
    $display("Test %0d: Read pointer wrap", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Fill and drain to advance read pointer
    fill_fifo(RAM_DEPTH, actual_writes);
    sync_cdc();
    drain_fifo(RAM_DEPTH, actual_reads);
    sync_cdc();
    check(actual_reads == RAM_DEPTH, "[REQ_READ_CONTROL] Should have read RAM_DEPTH items");
    check(mem_raddr == RAM_DEPTH, "[REQ_READ_CONTROL] Read pointer should be at RAM_DEPTH");
    
    // Need to advance to PTR_MAX+1 (16) to wrap
    fill_fifo(PTR_MAX - RAM_DEPTH + 1, actual_writes);
    sync_cdc();
    drain_fifo(PTR_MAX - RAM_DEPTH + 1, actual_reads);
    sync_cdc();
    check(actual_reads == PTR_MAX - RAM_DEPTH + 1, "[REQ_READ_CONTROL] Should have read enough to wrap");
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer should wrap to 0");
    
    // Advance 2 more
    fill_fifo(2, actual_writes);
    sync_cdc();
    drain_fifo(2, actual_reads);
    sync_cdc();
    check(actual_reads == 2, "[REQ_READ_CONTROL] Should have read 2 more items");
    check(mem_raddr == 2, "[REQ_READ_CONTROL] Read pointer should be 2 after wrap");
end
endtask

// Test 11: [REQ_GRAY_ENCODING] Write pointer Gray code
task test_write_gray_encoding;
begin
    logic success;
    test_num++;
    $display("Test %0d: Write Gray encoding", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Check zero
    check(mem_waddr == 0, "[REQ_GRAY_ENCODING] Write pointer should be 0");
    
    // Write and check nonzero
    write_data(success);
    check(success == 1, "[REQ_GRAY_ENCODING] Write should be accepted");
    check(mem_waddr == 1, "[REQ_GRAY_ENCODING] Write pointer should be 1");
    
    // Write more
    write_data(success);
    check(success == 1, "[REQ_GRAY_ENCODING] Write should be accepted");
    check(mem_waddr == 2, "[REQ_GRAY_ENCODING] Write pointer should be 2");
end
endtask

// Test 12: [REQ_GRAY_ENCODING] Read pointer Gray code
task test_read_gray_encoding;
begin
    logic success;
    test_num++;
    $display("Test %0d: Read Gray encoding", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Check zero
    check(mem_raddr == 0, "[REQ_GRAY_ENCODING] Read pointer should be 0");
    
    // Write and read to get nonzero
    write_data(success);
    sync_cdc();
    read_data(success);
    check(success == 1, "[REQ_GRAY_ENCODING] Read should be accepted");
    check(mem_raddr == 1, "[REQ_GRAY_ENCODING] Read pointer should be 1");
    
    write_data(success);
    sync_cdc();
    read_data(success);
    check(success == 1, "[REQ_GRAY_ENCODING] Read should be accepted");
    check(mem_raddr == 2, "[REQ_GRAY_ENCODING] Read pointer should be 2");
end
endtask

// Test 13: [REQ_GRAY_DECODING] Gray to binary conversion
task test_gray_decoding;
begin
    integer actual_writes;
    test_num++;
    $display("Test %0d: Gray decoding", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Write some data and check status signals
    fill_fifo(2, actual_writes);
    sync_cdc();
    check(actual_writes == 2, "[REQ_GRAY_DECODING] Should have written 2 items");
    check(wfull == 0, "[REQ_GRAY_DECODING] FIFO should not be full");
    check(rempty == 0, "[REQ_GRAY_DECODING] FIFO should not be empty");
    
    // Check levels through status signals
    check(walmost_full == 0, "[REQ_GRAY_DECODING] Should not be almost full");
    check(ralmost_empty == 0, "[REQ_GRAY_DECODING] Should not be almost empty");
end
endtask

// Test 14: [REQ_READ_DOMAIN_CDC] Read domain synchronization
task test_read_domain_cdc;
begin
    logic success;
    test_num++;
    $display("Test %0d: Read domain CDC", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Write data and check read domain sees it
    write_data(success);
    write_data(success);
    
    // Wait for synchronization
    repeat(4) wait_rclk;
    
    check(rempty == 0, "[REQ_READ_DOMAIN_CDC] Read domain should see data");
end
endtask

// Test 15: [REQ_WRITE_DOMAIN_CDC] Write domain synchronization
task test_write_domain_cdc;
begin
    logic success;
    test_num++;
    $display("Test %0d: Write domain CDC", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Read from empty FIFO and check write domain
    read_data(success);
    
    // Wait for synchronization
    repeat(4) wait_wclk;
    
    check(wfull == 0, "[REQ_WRITE_DOMAIN_CDC] Write domain should see empty FIFO");
end
endtask

// Test 16: [REQ_FIFO_LEVELS] FIFO level calculation
task test_fifo_levels;
begin
    integer actual_writes;
    test_num++;
    $display("Test %0d: FIFO levels", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Check empty level
    check(rempty == 1, "[REQ_FIFO_LEVELS] FIFO should be empty");
    check(wfull == 0, "[REQ_FIFO_LEVELS] FIFO should not be full");
    
    // Add data and check nonzero level
    fill_fifo(3, actual_writes);
    sync_cdc();
    check(actual_writes == 3, "[REQ_FIFO_LEVELS] Should have written 3 items");
    check(rempty == 0, "[REQ_FIFO_LEVELS] FIFO should not be empty");
    check(wfull == 0, "[REQ_FIFO_LEVELS] FIFO should not be full");
end
endtask

// Test 17: [REQ_WRITE_STATUS] Full and almost full
task test_write_status;
begin
    integer actual_writes;
    test_num++;
    $display("Test %0d: Write status", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Check not full initially
    check(wfull == 0, "[REQ_WRITE_STATUS] FIFO should not be full initially");
    
    // Fill to almost full threshold
    fill_fifo(ALMOST_FULL_THRESH, actual_writes);
    sync_cdc();
    check(actual_writes == ALMOST_FULL_THRESH, "[REQ_WRITE_STATUS] Should have written to almost full");
    check(walmost_full == 1, "[REQ_WRITE_STATUS] Should be almost full");
    check(wfull == 0, "[REQ_WRITE_STATUS] Should not be full yet");
    
    // Fill to full
    fill_fifo(1, actual_writes);
    sync_cdc();
    check(actual_writes == 1, "[REQ_WRITE_STATUS] Should have written one more");
    check(wfull == 1, "[REQ_WRITE_STATUS] FIFO should be full");
    check(walmost_full == 1, "[REQ_WRITE_STATUS] Should still be almost full");
end
endtask

// Test 18: [REQ_READ_STATUS] Empty and almost empty
task test_read_status;
begin
    integer actual_writes, actual_reads;
    test_num++;
    $display("Test %0d: Read status", test_num);
    
    do_write_reset();
    do_read_reset();
    
    // Check empty initially
    check(rempty == 1, "[REQ_READ_STATUS] FIFO should be empty");
    check(ralmost_empty == 1, "[REQ_READ_STATUS] Should be almost empty");
    
    // Add data
    fill_fifo(ALMOST_EMPTY_THRESH + 1, actual_writes);
    sync_cdc();
    check(actual_writes == ALMOST_EMPTY_THRESH + 1, "[REQ_READ_STATUS] Should have written enough");
    check(rempty == 0, "[REQ_READ_STATUS] FIFO should not be empty");
    check(ralmost_empty == 0, "[REQ_READ_STATUS] Should not be almost empty");
    
    // Drain to almost empty
    drain_fifo(1, actual_reads);
    sync_cdc();
    check(actual_reads == 1, "[REQ_READ_STATUS] Should have read one item");
    check(ralmost_empty == 1, "[REQ_READ_STATUS] Should be almost empty");
    check(rempty == 0, "[REQ_READ_STATUS] Should not be empty");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    wen = 0;
    ren = 0;
    wrst_n = 0;
    rrst_n = 0;
    
    // Run all tests
    test_write_reset();
    test_accepted_write();
    test_blocked_full_write();
    test_write_disabled();
    test_write_pointer_wrap();
    test_read_reset();
    test_accepted_read();
    test_empty_read_request();
    test_read_disabled();
    test_read_pointer_wrap();
    test_write_gray_encoding();
    test_read_gray_encoding();
    test_gray_decoding();
    test_read_domain_cdc();
    test_write_domain_cdc();
    test_fifo_levels();
    test_write_status();
    test_read_status();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #20000;
    $display("FAIL: Testbench timeout");
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
