`timescale 1ns/1ps

module tb_REQ_READ_DOMAIN_CDC;

parameter AWIDTH = 3;
parameter RAM_DEPTH = (1 << AWIDTH);
parameter CLOCK_CROSSING = 1;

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

// Internal DUT signals for verification (via hierarchical reference)
logic [AWIDTH:0] wr_ptr;
logic [AWIDTH:0] rd_ptr;
logic [AWIDTH:0] wr_gray;
logic [AWIDTH:0] rd_gray;
logic [AWIDTH:0] wr_gray_reg;
logic [AWIDTH:0] rd_gray_reg;
logic [AWIDTH:0] wr_gray_meta;
logic [AWIDTH:0] rd_gray_meta;
logic [AWIDTH:0] wr_gray_sync;
logic [AWIDTH:0] rd_gray_sync;

// Clock generation
always #5 wclk = ~wclk;
always #7 rclk = ~rclk;

// DUT instantiation
generic_fifo_ctrl #(
    .AWIDTH(AWIDTH),
    .RAM_DEPTH(RAM_DEPTH),
    .EARLY_READ(0),
    .CLOCK_CROSSING(CLOCK_CROSSING),
    .ALMOST_EMPTY_THRESH(1),
    .ALMOST_FULL_THRESH(RAM_DEPTH-2)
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

// Hierarchical references to internal signals
assign wr_ptr = dut.wr_ptr;
assign rd_ptr = dut.rd_ptr;
assign wr_gray = dut.wr_gray;
assign rd_gray = dut.rd_gray;
assign wr_gray_reg = dut.wr_gray_reg;
assign rd_gray_reg = dut.rd_gray_reg;
assign wr_gray_meta = dut.wr_gray_meta;
assign rd_gray_meta = dut.rd_gray_meta;
assign wr_gray_sync = dut.wr_gray_sync;
assign rd_gray_sync = dut.rd_gray_sync;

// Helper function: binary to gray
function [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
    bin2gray = (bin >> 1) ^ bin;
endfunction

// Helper function: gray to binary
function [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
    logic [AWIDTH:0] bin;
    begin
        bin = gray;
        for (int i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        gray2bin = bin;
    end
endfunction

// Task: reset write domain
task reset_write_domain();
    wrst_n = 0;
    @(negedge wclk);
    wrst_n = 1;
    @(posedge wclk);
endtask

// Task: reset read domain
task reset_read_domain();
    rrst_n = 0;
    @(negedge rclk);
    rrst_n = 1;
    @(posedge rclk);
endtask

// Task: write data
task write_data(input int num_writes);
    for (int i = 0; i < num_writes; i++) begin
        @(negedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
    end
endtask

// Task: read data
task read_data(input int num_reads);
    for (int i = 0; i < num_reads; i++) begin
        @(negedge rclk);
        ren = 1;
        @(posedge rclk);
        ren = 0;
    end
endtask

// Task: check read domain reset
task check_read_domain_reset();
    // Assert read reset
    rrst_n = 0;
    @(negedge rclk);
    @(posedge rclk);
    
    // Check synchronization registers are cleared
    if (rd_gray_reg !== 0)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared after read reset");
    if (wr_gray_meta !== 0)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared after read reset");
    if (wr_gray_sync !== 0)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared after read reset");
    
    // Release reset
    rrst_n = 1;
    @(posedge rclk);
endtask

// Task: check write pointer crossing
task check_write_pointer_crossing();
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_wr_gray_sync;
    
    // Write some data to advance write pointer
    write_data(3);
    
    // Wait for synchronization
    repeat (4) @(posedge rclk);
    
    // Check rd_gray_reg captures current read Gray code
    expected_wr_gray = bin2gray(wr_ptr);
    if (rd_gray_reg !== expected_wr_gray)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not updated with read Gray code");
    
    // Check write Gray code passed through synchronizer
    expected_wr_gray_sync = bin2gray(wr_ptr);
    if (wr_gray_sync !== expected_wr_gray_sync)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated with write Gray code");
    
    // Check meta stage
    if (wr_gray_meta !== expected_wr_gray_sync)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated with write Gray code");
endtask

// Task: check write pointer settled
task check_write_pointer_settled();
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_wr_gray_sync;
    
    // Write more data
    write_data(2);
    
    // Wait for synchronization to settle
    repeat (4) @(posedge rclk);
    
    // Check final synchronized values
    expected_wr_gray = bin2gray(wr_ptr);
    expected_wr_gray_sync = bin2gray(wr_ptr);
    
    if (wr_gray_sync !== expected_wr_gray_sync)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value");
    if (wr_gray_meta !== expected_wr_gray_sync)
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not settled to expected value");
    
    // Check that rd_gray_reg is still correct
    if (rd_gray_reg !== bin2gray(rd_ptr))
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not matching read pointer");
endtask

// Initial block
initial begin
    // Initialize inputs
    wen = 0;
    ren = 0;
    
    // Reset both domains
    wrst_n = 0;
    rrst_n = 0;
    repeat (2) @(posedge wclk);
    repeat (2) @(posedge rclk);
    wrst_n = 1;
    rrst_n = 1;
    @(posedge wclk);
    @(posedge rclk);
    
    // Scenario 1: read_domain_reset
    $display("Testing read_domain_reset scenario...");
    check_read_domain_reset();
    
    // Scenario 2: write_pointer_crossing
    $display("Testing write_pointer_crossing scenario...");
    check_write_pointer_crossing();
    
    // Scenario 3: write_pointer_settled
    $display("Testing write_pointer_settled scenario...");
    check_write_pointer_settled();
    
    // All tests passed
    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout");
end

endmodule
