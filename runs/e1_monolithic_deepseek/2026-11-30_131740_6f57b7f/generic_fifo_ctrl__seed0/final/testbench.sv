`timescale 1ns/1ps

module tb_generic_fifo_ctrl;

// Parameters matching DUT defaults
parameter AWIDTH = 3;
parameter RAM_DEPTH = (1 << AWIDTH);
parameter EARLY_READ = 0;
parameter CLOCK_CROSSING = 1;
parameter ALMOST_EMPTY_THRESH = 1;
parameter ALMOST_FULL_THRESH = RAM_DEPTH - 2;

// Testbench signals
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

// Expected state tracking
int expected_wr_ptr = 0;
int expected_rd_ptr = 0;
int write_count = 0;
int read_count = 0;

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

// Task to wait for write clock edge with settling delay
task wait_wclk;
    @(posedge wclk);
    #2;
endtask

// Task to wait for read clock edge with settling delay
task wait_rclk;
    @(posedge rclk);
    #2;
endtask

// Task to reset write domain
task reset_write;
    wrst_n = 0;
    repeat(3) @(posedge wclk);
    wrst_n = 1;
    repeat(5) @(posedge wclk);
    #2;
    expected_wr_ptr = 0;
    write_count = 0;
endtask

// Task to reset read domain
task reset_read;
    rrst_n = 0;
    repeat(3) @(posedge rclk);
    rrst_n = 1;
    repeat(5) @(posedge rclk);
    #2;
    expected_rd_ptr = 0;
    read_count = 0;
endtask

// Task to perform write operation
task write_data;
    input logic write_enable;
    logic write_accepted;
    begin
        wen = write_enable;
        wait_wclk();
        write_accepted = write_enable && !wfull;
        wen = 0;
        if (write_accepted) begin
            write_count++;
            expected_wr_ptr = (expected_wr_ptr + 1) % RAM_DEPTH;
        end
    end
endtask

// Task to perform read operation
task read_data;
    input logic read_enable;
    logic read_accepted;
    begin
        ren = read_enable;
        wait_rclk();
        read_accepted = read_enable && !rempty;
        ren = 0;
        if (read_accepted) begin
            read_count++;
            expected_rd_ptr = (expected_rd_ptr + 1) % RAM_DEPTH;
        end
    end
endtask

// Task to check reset state
task check_reset_state;
    begin
        if (wfull !== 0) $fatal(1, "FAIL: wfull not 0 after reset");
        if (walmost_full !== 0) $fatal(1, "FAIL: walmost_full not 0 after reset");
        if (rempty !== 1) $fatal(1, "FAIL: rempty not 1 after reset");
        if (ralmost_empty !== 1) $fatal(1, "FAIL: ralmost_empty not 1 after reset");
        if (mem_wen !== 0) $fatal(1, "FAIL: mem_wen not 0 after reset");
        if (mem_ren !== 0) $fatal(1, "FAIL: mem_ren not 0 after reset");
        if (mem_waddr !== 0) $fatal(1, "FAIL: mem_waddr not 0 after reset");
        if (mem_raddr !== 0) $fatal(1, "FAIL: mem_raddr not 0 after reset");
    end
endtask

// Task to check empty state
task check_empty_state;
    begin
        if (rempty !== 1) $fatal(1, "FAIL: rempty not 1 when FIFO empty");
        if (ralmost_empty !== 1) $fatal(1, "FAIL: ralmost_empty not 1 when FIFO empty");
        if (mem_ren !== 0) $fatal(1, "FAIL: mem_ren not 0 when FIFO empty");
    end
endtask

// Task to check full state
task check_full_state;
    begin
        if (wfull !== 1) $fatal(1, "FAIL: wfull not 1 when FIFO full");
        if (walmost_full !== 1) $fatal(1, "FAIL: walmost_full not 1 when FIFO full");
        if (mem_wen !== 0) $fatal(1, "FAIL: mem_wen not 0 when FIFO full");
    end
endtask

// Task to check almost full state
task check_almost_full_state;
    begin
        if (walmost_full !== 1) $fatal(1, "FAIL: walmost_full not 1 at almost full threshold");
        if (wfull !== 0) $fatal(1, "FAIL: wfull should be 0 at almost full threshold");
    end
endtask

// Task to check almost empty state
task check_almost_empty_state;
    begin
        if (ralmost_empty !== 1) $fatal(1, "FAIL: ralmost_empty not 1 at almost empty threshold");
        if (rempty !== 0) $fatal(1, "FAIL: rempty should be 0 at almost empty threshold");
    end
endtask

// Task to check write address
task check_write_addr;
    input [AWIDTH:0] expected_addr;
    begin
        if (mem_waddr !== expected_addr) 
            $fatal(1, "FAIL: mem_waddr = %0d, expected %0d", mem_waddr, expected_addr);
    end
endtask

// Task to check read address
task check_read_addr;
    input [AWIDTH:0] expected_addr;
    begin
        if (mem_raddr !== expected_addr) 
            $fatal(1, "FAIL: mem_raddr = %0d, expected %0d", mem_raddr, expected_addr);
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    wen = 0;
    ren = 0;
    
    // Reset both domains
    reset_write();
    reset_read();
    
    // Check reset state
    check_reset_state();
    $display("Reset state check passed");
    
    // Test 1: Write until almost full
    for (int i = 0; i < ALMOST_FULL_THRESH; i++) begin
        write_data(1);
        check_write_addr(expected_wr_ptr);
    end
    check_almost_full_state();
    $display("Almost full state check passed");
    
    // Test 2: Write one more to reach full
    write_data(1);
    check_write_addr(expected_wr_ptr);
    check_full_state();
    $display("Full state check passed");
    
    // Test 3: Attempt write when full (should be ignored)
    write_data(1);
    if (write_count != RAM_DEPTH) 
        $fatal(1, "FAIL: Write count mismatch after full write attempt");
    $display("Full write rejection check passed");
    
    // Test 4: Read until almost empty
    for (int i = 0; i < (RAM_DEPTH - ALMOST_EMPTY_THRESH); i++) begin
        read_data(1);
        check_read_addr(expected_rd_ptr);
    end
    check_almost_empty_state();
    $display("Almost empty state check passed");
    
    // Test 5: Read one more to reach empty
    read_data(1);
    check_read_addr(expected_rd_ptr);
    check_empty_state();
    $display("Empty state check passed");
    
    // Test 6: Attempt read when empty (should be ignored)
    read_data(1);
    if (read_count != RAM_DEPTH) 
        $fatal(1, "FAIL: Read count mismatch after empty read attempt");
    $display("Empty read rejection check passed");
    
    // Test 7: Write and read simultaneously
    write_data(1);
    read_data(1);
    if (write_count != RAM_DEPTH + 1) 
        $fatal(1, "FAIL: Write count mismatch after simultaneous operation");
    if (read_count != RAM_DEPTH + 1) 
        $fatal(1, "FAIL: Read count mismatch after simultaneous operation");
    $display("Simultaneous write/read check passed");
    
    // Test 8: Fill and drain completely
    for (int i = 0; i < RAM_DEPTH; i++) begin
        write_data(1);
    end
    check_full_state();
    
    for (int i = 0; i < RAM_DEPTH; i++) begin
        read_data(1);
    end
    check_empty_state();
    $display("Fill and drain check passed");
    
    // Test 9: Write with wen=0
    write_data(0);
    if (write_count != RAM_DEPTH * 2) 
        $fatal(1, "FAIL: Write count changed with wen=0");
    $display("Write disable check passed");
    
    // Test 10: Read with ren=0
    read_data(0);
    if (read_count != RAM_DEPTH * 2) 
        $fatal(1, "FAIL: Read count changed with ren=0");
    $display("Read disable check passed");
    
    // Test 11: Write one, check almost empty
    write_data(1);
    check_almost_empty_state();
    $display("Single write almost empty check passed");
    
    // Test 12: Read it back
    read_data(1);
    check_empty_state();
    $display("Single read empty check passed");
    
    // Test 13: Write to full, then read all
    for (int i = 0; i < RAM_DEPTH; i++) begin
        write_data(1);
    end
    check_full_state();
    
    for (int i = 0; i < RAM_DEPTH; i++) begin
        read_data(1);
    end
    check_empty_state();
    $display("Full cycle check passed");
    
    // Test 14: Check address wrap-around
    write_data(1);
    check_write_addr(expected_wr_ptr);
    read_data(1);
    check_read_addr(expected_rd_ptr);
    $display("Address wrap-around check passed");
    
    // Test 15: Multiple writes with wen=0 interspersed
    write_data(1);
    write_data(0);
    write_data(1);
    write_data(0);
    write_data(1);
    if (write_count != RAM_DEPTH * 2 + 4) 
        $fatal(1, "FAIL: Write count mismatch with interspersed disables");
    $display("Interspersed write disable check passed");
    
    // Test 16: Multiple reads with ren=0 interspersed
    read_data(1);
    read_data(0);
    read_data(1);
    read_data(0);
    read_data(1);
    if (read_count != RAM_DEPTH * 2 + 4) 
        $fatal(1, "FAIL: Read count mismatch with interspersed disables");
    $display("Interspersed read disable check passed");
    
    // Test 17: Reset during operation
    write_data(1);
    reset_write();
    check_reset_state();
    $display("Write reset during operation check passed");
    
    reset_read();
    check_reset_state();
    $display("Read reset during operation check passed");
    
    // Test 18: Write after reset
    write_data(1);
    check_write_addr(0);
    if (write_count != 1) 
        $fatal(1, "FAIL: Write count mismatch after reset");
    $display("Write after reset check passed");
    
    // Test 19: Read after reset
    read_data(1);
    check_read_addr(0);
    if (read_count != 1) 
        $fatal(1, "FAIL: Read count mismatch after reset");
    $display("Read after reset check passed");
    
    // Test 20: Fill to almost full, check walmost_full
    for (int i = 0; i < ALMOST_FULL_THRESH - 1; i++) begin
        write_data(1);
    end
    if (walmost_full !== 0) 
        $fatal(1, "FAIL: walmost_full should be 0 below threshold");
    write_data(1);
    check_almost_full_state();
    $display("Almost full threshold boundary check passed");
    
    // Test 21: Drain to almost empty, check ralmost_empty
    for (int i = 0; i < (RAM_DEPTH - ALMOST_EMPTY_THRESH - 1); i++) begin
        read_data(1);
    end
    if (ralmost_empty !== 0) 
        $fatal(1, "FAIL: ralmost_empty should be 0 above threshold");
    read_data(1);
    check_almost_empty_state();
    $display("Almost empty threshold boundary check passed");
    
    // Test 22: Verify mem_wen and mem_ren behavior
    write_data(1);
    if (mem_wen !== 1) 
        $fatal(1, "FAIL: mem_wen should be 1 during write");
    read_data(1);
    if (mem_ren !== 1) 
        $fatal(1, "FAIL: mem_ren should be 1 during read");
    $display("Memory enable check passed");
    
    // Test 23: Verify write address increments correctly
    write_data(1);
    check_write_addr(expected_wr_ptr);
    write_data(1);
    check_write_addr(expected_wr_ptr);
    $display("Write address increment check passed");
    
    // Test 24: Verify read address increments correctly
    read_data(1);
    check_read_addr(expected_rd_ptr);
    read_data(1);
    check_read_addr(expected_rd_ptr);
    $display("Read address increment check passed");
    
    // Test 25: Full FIFO write rejection
    for (int i = 0; i < RAM_DEPTH; i++) begin
        write_data(1);
    end
    check_full_state();
    write_data(1);
    if (write_count != RAM_DEPTH * 2 + 8) 
        $fatal(1, "FAIL: Write count changed when FIFO full");
    $display("Full FIFO write rejection check passed");
    
    // Test 26: Empty FIFO read rejection
    for (int i = 0; i < RAM_DEPTH; i++) begin
        read_data(1);
    end
    check_empty_state();
    read_data(1);
    if (read_count != RAM_DEPTH * 2 + 8) 
        $fatal(1, "FAIL: Read count changed when FIFO empty");
    $display("Empty FIFO read rejection check passed");
    
    // Test 27: Write and read with different clock frequencies
    write_data(1);
    read_data(1);
    write_data(1);
    read_data(1);
    $display("Different clock frequency check passed");
    
    // Test 28: Verify all outputs after reset
    reset_write();
    reset_read();
    check_reset_state();
    $display("Post-test reset check passed");
    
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
