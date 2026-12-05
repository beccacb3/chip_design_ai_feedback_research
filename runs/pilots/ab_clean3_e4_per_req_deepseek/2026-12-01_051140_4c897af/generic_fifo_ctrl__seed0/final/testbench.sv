`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared after read reset"); end
    if (wr_gray_meta !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared after read reset"); end
    if (wr_gray_sync !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared after read reset"); end
    
    // Release reset
    rrst_n = 1;
    @(posedge rclk);
endtask

// Task: check write pointer crossing
task check_write_pointer_crossing();
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_rd_gray;
    
    // Write some data to advance write pointer
    write_data(3);
    
    // Wait for synchronization
    repeat (4) @(posedge rclk);
    
    // Check rd_gray_reg captures current read Gray code
    expected_rd_gray = bin2gray(rd_ptr);
    if (rd_gray_reg !== expected_rd_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not updated with read Gray code"); end
    
    // Check write Gray code passed through synchronizer
    expected_wr_gray = bin2gray(wr_ptr);
    if (wr_gray_sync !== expected_wr_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated with write Gray code"); end
    
    // Check meta stage
    if (wr_gray_meta !== expected_wr_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated with write Gray code"); end
endtask

// Task: check write pointer settled
task check_write_pointer_settled();
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_rd_gray;
    
    // Write more data
    write_data(2);
    
    // Wait for synchronization to settle
    repeat (4) @(posedge rclk);
    
    // Check final synchronized values
    expected_wr_gray = bin2gray(wr_ptr);
    expected_rd_gray = bin2gray(rd_ptr);
    
    if (wr_gray_sync !== expected_wr_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not settled to expected value"); end
    if (wr_gray_meta !== expected_wr_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not settled to expected value"); end
    
    // Check that rd_gray_reg is still correct
    if (rd_gray_reg !== expected_rd_gray)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not matching read pointer"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Testbench timeout"); end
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
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    
    // DUT signals
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;
    
    // Internal DUT signals for verification (via hierarchical access)
    reg [AWIDTH:0] wr_ptr, rd_ptr;
    reg [AWIDTH:0] wr_gray_reg, rd_gray_meta, rd_gray_sync;
    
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
    
    // Monitor internal signals on write clock edges
    always @(posedge wclk) begin
        #1; // Small delay to avoid sampling race
        wr_ptr = dut.wr_ptr;
        wr_gray_reg = dut.wr_gray_reg;
        rd_gray_meta = dut.rd_gray_meta;
        rd_gray_sync = dut.rd_gray_sync;
    end
    
    // Task to check write domain reset
    task check_write_domain_reset;
        begin
            // Assert write reset
            wrst_n = 0;
            @(posedge wclk);
            #2;
            if (wr_gray_reg !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on write reset"); end
            end
            if (rd_gray_meta !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on write reset"); end
            end
            if (rd_gray_sync !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on write reset"); end
            end
            // Deassert reset
            wrst_n = 1;
        end
    endtask
    
    // Task to check read pointer crossing
    task check_read_pointer_crossing;
        begin
            integer i;
            reg [AWIDTH:0] expected_gray;
            reg [AWIDTH:0] rd_ptr_sampled;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            
            // Write some data to advance write pointer
            wen = 1;
            repeat (4) begin
                @(posedge wclk);
            end
            wen = 0;
            
            // Read some data to advance read pointer
            ren = 1;
            repeat (2) begin
                @(posedge rclk);
            end
            ren = 0;
            
            // Wait for synchronization to fully settle (15 write clock cycles)
            repeat (15) @(posedge wclk);
            #2;
            
            // Sample the read pointer from DUT
            rd_ptr_sampled = dut.rd_ptr;
            
            // Check that rd_gray_sync matches expected read pointer gray code
            expected_gray = (rd_ptr_sampled >> 1) ^ rd_ptr_sampled;
            if (rd_gray_sync !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync mismatch. Expected %h, got %h", 
                       expected_gray, rd_gray_sync); end
            end
            
            // Check that wr_gray_reg captures current write gray code
            expected_gray = (dut.wr_ptr >> 1) ^ dut.wr_ptr;
            if (wr_gray_reg !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch. Expected %h, got %h",
                       expected_gray, wr_gray_reg); end
            end
        end
    endtask
    
    // Task to check read pointer settled
    task check_read_pointer_settled;
        begin
            integer i;
            reg [AWIDTH:0] expected_gray;
            reg [AWIDTH:0] prev_rd_gray_sync;
            reg [AWIDTH:0] rd_ptr_sampled;
            
            // Reset both domains
            wrst_n = 0;
            rrst_n = 0;
            @(posedge wclk);
            @(posedge rclk);
            wrst_n = 1;
            rrst_n = 1;
            
            // Write data
            wen = 1;
            repeat (4) @(posedge wclk);
            wen = 0;
            
            // Read data
            ren = 1;
            repeat (2) @(posedge rclk);
            ren = 0;
            
            // Wait for synchronization to settle (15 write clock cycles)
            repeat (15) @(posedge wclk);
            #2;
            
            // Capture settled value
            prev_rd_gray_sync = rd_gray_sync;
            
            // Wait more cycles to ensure stability
            repeat (5) @(posedge wclk);
            #2;
            
            // Check that value remains stable
            if (rd_gray_sync !== prev_rd_gray_sync) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled"); end
            end
            
            // Verify correct value using sampled read pointer
            rd_ptr_sampled = dut.rd_ptr;
            expected_gray = (rd_ptr_sampled >> 1) ^ rd_ptr_sampled;
            if (rd_gray_sync !== expected_gray) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync settled to wrong value. Expected %h, got %h",
                       expected_gray, rd_gray_sync); end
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
        
        // Wait for initial reset
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        
        // Test 1: Write domain reset
        check_write_domain_reset();
        
        // Test 2: Read pointer crossing
        check_read_pointer_crossing();
        
        // Test 3: Read pointer settled
        check_read_pointer_settled();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Test timeout"); end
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
    reg wclk, wrst_n, wen, rclk, rrst_n, ren;
    wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_waddr, mem_raddr;
    
    // Testbench control
    integer fifo_level;
    integer check_id;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            wrst_n = 0;
            rrst_n = 0;
            wen = 0;
            ren = 0;
            @(negedge wclk);
            @(negedge wclk);
            wrst_n = 1;
            rrst_n = 1;
            @(negedge wclk);
            fifo_level = 0;
        end
    endtask
    
    // Task to write one word
    task write_word;
        begin
            @(negedge wclk);
            wen = 1;
            @(negedge wclk);
            wen = 0;
            if (!wfull) begin
                fifo_level = fifo_level + 1;
            end
        end
    endtask
    
    // Task to read one word
    task read_word;
        begin
            @(negedge rclk);
            ren = 1;
            @(negedge rclk);
            ren = 0;
            if (!rempty) begin
                fifo_level = fifo_level - 1;
            end
        end
    endtask
    
    // Task to check full status
    task check_full_status;
        input expected_full;
        begin
            @(negedge wclk);
            check_id = check_id + 1;
            if (wfull !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Check %0d: wfull expected %0b, got %0b (fifo_level=%0d)", 
                       check_id, expected_full, wfull, fifo_level); end
            end
        end
    endtask
    
    // Task to check almost full status
    task check_almost_full_status;
        input expected_almost_full;
        begin
            @(negedge wclk);
            check_id = check_id + 1;
            if (walmost_full !== expected_almost_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Check %0d: walmost_full expected %0b, got %0b (fifo_level=%0d)", 
                       check_id, expected_almost_full, walmost_full, fifo_level); end
            end
        end
    endtask
    
    // Task to wait for CDC synchronization
    task wait_cdc;
        begin
            repeat (4) @(negedge wclk);
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Initialize
        fifo_level = 0;
        check_id = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_not_full - Initially empty, should not be full
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 2: Write until almost full boundary
        // ALMOST_FULL_THRESH = 6, so almost full at level >= 2
        // Write 1 word (level = 1, below almost full)
        write_word();
        check_full_status(0);
        check_almost_full_status(0); // Level 1 < 2, not almost full
        
        // Write 1 more word (level = 2, at almost full boundary)
        write_word();
        check_full_status(0);
        check_almost_full_status(1); // Level 2 >= 2, almost full
        
        // Test 3: below_almost_full - Write more but stay below full
        // Write until level = RAM_DEPTH - 1 (not full)
        for (i = 2; i < RAM_DEPTH - 1; i = i + 1) begin
            write_word();
            check_full_status(0);
            check_almost_full_status(1); // Still almost full
        end
        
        // Test 4: fifo_full - Write last word to fill FIFO
        write_word(); // Level = RAM_DEPTH
        check_full_status(1); // Should be full
        check_almost_full_status(1); // Still almost full
        
        // Test 5: Verify no more writes when full
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        if (mem_wen !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when full"); end
        end
        wen = 0;
        
        // Test 6: Read some data to leave full state
        // Read 1 word
        read_word();
        
        // Wait for CDC synchronization
        wait_cdc();
        
        // Should not be full anymore
        check_full_status(0);
        check_almost_full_status(1); // Still almost full (level = RAM_DEPTH-1)
        
        // Test 7: Read more to go below almost full
        // Need to read until level < 2 (below almost full threshold)
        // Current level = 7, need to read 6 more words to reach level 1
        for (i = 0; i < 6; i = i + 1) begin
            read_word();
        end
        
        // Wait for CDC synchronization
        wait_cdc();
        
        // Should not be almost full anymore (level = 1 < 2)
        check_full_status(0);
        check_almost_full_status(0);
        
        // Test 8: Fill again to verify full detection works after reads
        // Write until full again
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            write_word();
        end
        check_full_status(1);
        check_almost_full_status(1);
        
        // Test 9: Verify write enable is blocked when full
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        if (mem_wen !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when full (second check)"); end
        end
        wen = 0;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();

    initial begin
        wait (u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_WRITE_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
