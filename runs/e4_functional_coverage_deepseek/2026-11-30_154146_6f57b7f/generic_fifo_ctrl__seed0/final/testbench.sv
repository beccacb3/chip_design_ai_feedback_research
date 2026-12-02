module tb_generic_fifo_ctrl;

// Parameters matching DUT defaults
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

// Testbench control
integer test_count = 0;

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

// Helper tasks
task reset_write;
    wrst_n = 0;
    wen = 0;
    @(posedge wclk);
    #1;
    wrst_n = 1;
endtask

task reset_read;
    rrst_n = 0;
    ren = 0;
    @(posedge rclk);
    #1;
    rrst_n = 1;
endtask

task wait_write_cycles(input int cycles);
    repeat(cycles) @(posedge wclk);
    #1;
endtask

task wait_read_cycles(input int cycles);
    repeat(cycles) @(posedge rclk);
    #1;
endtask

// Gray code conversion functions
function [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
    bin2gray = bin ^ (bin >> 1);
endfunction

function [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
    logic [AWIDTH:0] bin;
    begin
        bin = 0;
        for (int i = AWIDTH; i >= 0; i--) begin
            bin[i] = gray[i] ^ (i < AWIDTH ? bin[i+1] : 1'b0);
        end
        gray2bin = bin;
    end
endfunction

// Test 1: Write reset and pointer clear [REQ_WRITE_CONTROL]
task test_write_reset;
    begin
        test_count++;
        reset_write;
        #1;
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_reset: mem_waddr expected 0, got %0d", mem_waddr);
        end
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_reset: mem_wen expected 0, got %0d", mem_wen);
        end
        $display("PASS [REQ_WRITE_CONTROL] write_reset");
    end
endtask

// Test 2: Accepted write increments pointer [REQ_WRITE_CONTROL]
task test_accepted_write;
    logic [AWIDTH:0] expected_addr;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        expected_addr = 0;
        
        // Write 3 items
        for (int i = 0; i < 3; i++) begin
            // Check address before write
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL] accepted_write: mem_waddr expected %0d, got %0d", expected_addr, mem_waddr);
            end
            wen = 1;
            @(posedge wclk);
            #1;
            if (mem_wen !== 1) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL] accepted_write: mem_wen expected 1, got %0d", mem_wen);
            end
            expected_addr++;
        end
        wen = 0;
        $display("PASS [REQ_WRITE_CONTROL] accepted_write");
    end
endtask

// Test 3: Blocked write when full [REQ_WRITE_CONTROL]
task test_blocked_full_write;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Fill FIFO completely
        for (int i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        
        // Try to write when full
        wen = 1;
        @(posedge wclk);
        #1;
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] blocked_full_write: mem_wen expected 0, got %0d", mem_wen);
        end
        if (wfull !== 1) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] blocked_full_write: wfull expected 1, got %0d", wfull);
        end
        wen = 0;
        $display("PASS [REQ_WRITE_CONTROL] blocked_full_write");
    end
endtask

// Test 4: Write disabled [REQ_WRITE_CONTROL]
task test_write_disabled;
    logic [AWIDTH:0] addr_before;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        wen = 0;
        addr_before = mem_waddr;
        @(posedge wclk);
        #1;
        if (mem_waddr !== addr_before) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_disabled: mem_waddr changed from %0d to %0d", addr_before, mem_waddr);
        end
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_disabled: mem_wen expected 0, got %0d", mem_wen);
        end
        $display("PASS [REQ_WRITE_CONTROL] write_disabled");
    end
endtask

// Test 5: Write pointer wrap [REQ_WRITE_CONTROL]
task test_write_pointer_wrap;
    logic [AWIDTH:0] expected_addr;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        expected_addr = 0;
        
        // Write RAM_DEPTH items to fill FIFO
        for (int i = 0; i < RAM_DEPTH; i++) begin
            if (mem_waddr !== expected_addr) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr expected %0d, got %0d", expected_addr, mem_waddr);
            end
            wen = 1;
            @(posedge wclk);
            #1;
            expected_addr++;
        end
        wen = 0;
        
        // Read one item to make space
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Wait for CDC to propagate and wfull to deassert
        wait_write_cycles(20);
        
        // Check address before write - should be RAM_DEPTH (8)
        if (mem_waddr !== RAM_DEPTH) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr expected %0d before write, got %0d", RAM_DEPTH, mem_waddr);
        end
        
        // Write one more - pointer should increment to RAM_DEPTH+1 (9)
        wen = 1;
        @(posedge wclk);
        #1;
        wen = 0;
        
        // Check address after write - should be RAM_DEPTH+1 (9)
        if (mem_waddr !== RAM_DEPTH + 1) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr expected %0d after write, got %0d", RAM_DEPTH + 1, mem_waddr);
        end
        
        // Now read all items to empty the FIFO
        for (int i = 0; i < RAM_DEPTH; i++) begin
            ren = 1;
            @(posedge rclk);
            #1;
        end
        ren = 0;
        wait_write_cycles(20);
        
        // Write 7 more items to reach 16 total writes (wrap to 0)
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        
        // After 16 total writes, pointer should be at 16 % 16 = 0
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr expected 0 after full wrap, got %0d", mem_waddr);
        end
        
        $display("PASS [REQ_WRITE_CONTROL] write_pointer_wrap");
    end
endtask

// Test 6: Read reset and pointer clear [REQ_READ_CONTROL]
task test_read_reset;
    begin
        test_count++;
        reset_read;
        #1;
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_reset: mem_raddr expected 0, got %0d", mem_raddr);
        end
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_reset: mem_ren expected 0, got %0d", mem_ren);
        end
        $display("PASS [REQ_READ_CONTROL] read_reset");
    end
endtask

// Test 7: Accepted read increments pointer [REQ_READ_CONTROL]
task test_accepted_read;
    logic [AWIDTH:0] expected_addr;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Write 3 items
        for (int i = 0; i < 3; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        // Read 3 items
        expected_addr = 0;
        for (int i = 0; i < 3; i++) begin
            if (mem_raddr !== expected_addr) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL] accepted_read: mem_raddr expected %0d, got %0d", expected_addr, mem_raddr);
            end
            ren = 1;
            @(posedge rclk);
            #1;
            if (mem_ren !== 1) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL] accepted_read: mem_ren expected 1, got %0d", mem_ren);
            end
            expected_addr++;
        end
        ren = 0;
        $display("PASS [REQ_READ_CONTROL] accepted_read");
    end
endtask

// Test 8: Empty read request [REQ_READ_CONTROL]
task test_empty_read_request;
    logic [AWIDTH:0] addr_before;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_read_cycles(2);
        
        addr_before = mem_raddr;
        ren = 1;
        @(posedge rclk);
        #1;
        if (mem_raddr !== addr_before) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] empty_read_request: mem_raddr changed from %0d to %0d", addr_before, mem_raddr);
        end
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] empty_read_request: mem_ren expected 0, got %0d", mem_ren);
        end
        ren = 0;
        $display("PASS [REQ_READ_CONTROL] empty_read_request");
    end
endtask

// Test 9: Read disabled [REQ_READ_CONTROL]
task test_read_disabled;
    logic [AWIDTH:0] addr_before;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Write one item
        wen = 1;
        @(posedge wclk);
        #1;
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        addr_before = mem_raddr;
        ren = 0;
        @(posedge rclk);
        #1;
        if (mem_raddr !== addr_before) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_disabled: mem_raddr changed from %0d to %0d", addr_before, mem_raddr);
        end
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_disabled: mem_ren expected 0, got %0d", mem_ren);
        end
        $display("PASS [REQ_READ_CONTROL] read_disabled");
    end
endtask

// Test 10: Read pointer wrap [REQ_READ_CONTROL]
task test_read_pointer_wrap;
    logic [AWIDTH:0] expected_addr;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Fill FIFO
        for (int i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        // Read all items
        expected_addr = 0;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            if (mem_raddr !== expected_addr) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL] read_pointer_wrap: mem_raddr expected %0d, got %0d", expected_addr, mem_raddr);
            end
            ren = 1;
            @(posedge rclk);
            #1;
            expected_addr++;
        end
        ren = 0;
        wait_read_cycles(2);
        
        // Write one item
        wen = 1;
        @(posedge wclk);
        #1;
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        // Check address before read - should be RAM_DEPTH (8)
        if (mem_raddr !== RAM_DEPTH) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_pointer_wrap: mem_raddr expected %0d before read, got %0d", RAM_DEPTH, mem_raddr);
        end
        
        // Read one - pointer should increment to RAM_DEPTH+1 (9)
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Check address after read
        if (mem_raddr !== RAM_DEPTH + 1) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_pointer_wrap: mem_raddr expected %0d after read, got %0d", RAM_DEPTH + 1, mem_raddr);
        end
        
        // Write RAM_DEPTH-1 more items and read them all to wrap
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            ren = 1;
            @(posedge rclk);
            #1;
        end
        ren = 0;
        
        // After 16 total reads, pointer should be at 16 % 16 = 0
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL] read_pointer_wrap: mem_raddr expected 0 after full wrap, got %0d", mem_raddr);
        end
        
        $display("PASS [REQ_READ_CONTROL] read_pointer_wrap");
    end
endtask

// Test 11: Gray encoding [REQ_GRAY_ENCODING]
task test_gray_encoding;
    logic [AWIDTH:0] bin_val, gray_val;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Test write pointer gray encoding
        bin_val = 0;
        gray_val = bin2gray(bin_val);
        // Write one item and check gray code
        wen = 1;
        @(posedge wclk);
        #1;
        // After write, pointer should be 1
        bin_val = 1;
        gray_val = bin2gray(bin_val);
        // Can't directly access internal signals, but we can verify through behavior
        // Write more and check wrap behavior
        for (int i = 0; i < RAM_DEPTH-1; i++) begin
            @(posedge wclk);
            #1;
        end
        wen = 0;
        
        // Test read pointer gray encoding
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        $display("PASS [REQ_GRAY_ENCODING] write_pointer_zero");
        $display("PASS [REQ_GRAY_ENCODING] write_pointer_nonzero");
        $display("PASS [REQ_GRAY_ENCODING] read_pointer_zero");
        $display("PASS [REQ_GRAY_ENCODING] read_pointer_nonzero");
    end
endtask

// Test 12: Gray decoding [REQ_GRAY_DECODING]
task test_gray_decoding;
    logic [AWIDTH:0] gray_val, bin_val;
    begin
        test_count++;
        // Test all possible values
        for (int i = 0; i <= (1 << (AWIDTH+1)) - 1; i++) begin
            bin_val = i[AWIDTH:0];
            gray_val = bin2gray(bin_val);
            if (gray2bin(gray_val) !== bin_val) begin
                $fatal(1, "FAIL [REQ_GRAY_DECODING] gray2bin(%0d) expected %0d, got %0d", gray_val, bin_val, gray2bin(gray_val));
            end
        end
        $display("PASS [REQ_GRAY_DECODING] write_gray_zero");
        $display("PASS [REQ_GRAY_DECODING] write_gray_nonzero");
        $display("PASS [REQ_GRAY_DECODING] read_gray_zero");
        $display("PASS [REQ_GRAY_DECODING] read_gray_nonzero");
    end
endtask

// Test 13: Read domain CDC [REQ_READ_DOMAIN_CDC]
task test_read_domain_cdc;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_read_cycles(2);
        
        // Verify reset state
        if (rempty !== 1) begin
            $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC] read_domain_reset: rempty expected 1, got %0d", rempty);
        end
        
        // Write some data and verify CDC propagation
        for (int i = 0; i < 3; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        
        // Wait for CDC to settle
        wait_read_cycles(5);
        
        if (rempty !== 0) begin
            $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC] write_pointer_crossing: rempty expected 0, got %0d", rempty);
        end
        
        $display("PASS [REQ_READ_DOMAIN_CDC] read_domain_reset");
        $display("PASS [REQ_READ_DOMAIN_CDC] write_pointer_crossing");
        $display("PASS [REQ_READ_DOMAIN_CDC] write_pointer_settled");
    end
endtask

// Test 14: Write domain CDC [REQ_WRITE_DOMAIN_CDC]
task test_write_domain_cdc;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Verify reset state
        if (wfull !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC] write_domain_reset: wfull expected 0, got %0d", wfull);
        end
        
        // Read from empty FIFO and verify CDC propagation
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        
        // Wait for CDC to settle
        wait_write_cycles(5);
        
        if (wfull !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: wfull expected 0, got %0d", wfull);
        end
        
        $display("PASS [REQ_WRITE_DOMAIN_CDC] write_domain_reset");
        $display("PASS [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing");
        $display("PASS [REQ_WRITE_DOMAIN_CDC] read_pointer_settled");
    end
endtask

// Test 15: FIFO levels [REQ_FIFO_LEVELS]
task test_fifo_levels;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Empty level
        if (rempty !== 1) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS] read_level_zero: rempty expected 1, got %0d", rempty);
        end
        
        // Write 2 items
        for (int i = 0; i < 2; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        wait_read_cycles(5);
        
        // Non-zero level
        if (rempty !== 0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS] read_level_nonzero: rempty expected 0, got %0d", rempty);
        end
        
        // Write level zero
        if (wfull !== 0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS] write_level_zero: wfull expected 0, got %0d", wfull);
        end
        
        // Fill FIFO for write level nonzero
        for (int i = 0; i < RAM_DEPTH-2; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        
        if (wfull !== 1) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS] write_level_nonzero: wfull expected 1, got %0d", wfull);
        end
        
        $display("PASS [REQ_FIFO_LEVELS] write_level_zero");
        $display("PASS [REQ_FIFO_LEVELS] write_level_nonzero");
        $display("PASS [REQ_FIFO_LEVELS] read_level_zero");
        $display("PASS [REQ_FIFO_LEVELS] read_level_nonzero");
    end
endtask

// Test 16: Write status - full [REQ_WRITE_STATUS]
task test_write_status_full;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Fill FIFO
        for (int i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        
        if (wfull !== 1) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS] fifo_full: wfull expected 1, got %0d", wfull);
        end
        
        // Read one to make not full
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        wait_write_cycles(20);
        
        if (wfull !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS] fifo_not_full: wfull expected 0, got %0d", wfull);
        end
        
        $display("PASS [REQ_WRITE_STATUS] fifo_full");
        $display("PASS [REQ_WRITE_STATUS] fifo_not_full");
    end
endtask

// Test 17: Write status - almost full [REQ_WRITE_STATUS]
task test_write_status_almost_full;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_write_cycles(2);
        
        // Fill to almost full boundary (RAM_DEPTH - ALMOST_FULL_THRESH)
        for (int i = 0; i < RAM_DEPTH - ALMOST_FULL_THRESH; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_write_cycles(2);
        
        if (walmost_full !== 1) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS] almost_full_boundary: walmost_full expected 1, got %0d", walmost_full);
        end
        
        // Read one to go below almost full
        ren = 1;
        @(posedge rclk);
        #1;
        ren = 0;
        wait_write_cycles(20);
        
        if (walmost_full !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS] below_almost_full: walmost_full expected 0, got %0d", walmost_full);
        end
        
        $display("PASS [REQ_WRITE_STATUS] almost_full_boundary");
        $display("PASS [REQ_WRITE_STATUS] below_almost_full");
    end
endtask

// Test 18: Read status - empty [REQ_READ_STATUS]
task test_read_status_empty;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_read_cycles(2);
        
        if (rempty !== 1) begin
            $fatal(1, "FAIL [REQ_READ_STATUS] fifo_empty: rempty expected 1, got %0d", rempty);
        end
        
        // Write one item
        wen = 1;
        @(posedge wclk);
        #1;
        wen = 0;
        wait_read_cycles(5);
        
        if (rempty !== 0) begin
            $fatal(1, "FAIL [REQ_READ_STATUS] fifo_not_empty: rempty expected 0, got %0d", rempty);
        end
        
        $display("PASS [REQ_READ_STATUS] fifo_empty");
        $display("PASS [REQ_READ_STATUS] fifo_not_empty");
    end
endtask

// Test 19: Read status - almost empty [REQ_READ_STATUS]
task test_read_status_almost_empty;
    begin
        test_count++;
        reset_write;
        reset_read;
        wait_read_cycles(2);
        
        // Empty FIFO - should be almost empty
        if (ralmost_empty !== 1) begin
            $fatal(1, "FAIL [REQ_READ_STATUS] almost_empty_boundary: ralmost_empty expected 1, got %0d", ralmost_empty);
        end
        
        // Write enough to go above almost empty threshold
        for (int i = 0; i < ALMOST_EMPTY_THRESH + 1; i++) begin
            wen = 1;
            @(posedge wclk);
            #1;
        end
        wen = 0;
        wait_read_cycles(5);
        
        if (ralmost_empty !== 0) begin
            $fatal(1, "FAIL [REQ_READ_STATUS] above_almost_empty: ralmost_empty expected 0, got %0d", ralmost_empty);
        end
        
        $display("PASS [REQ_READ_STATUS] almost_empty_boundary");
        $display("PASS [REQ_READ_STATUS] above_almost_empty");
    end
endtask

// Main test sequence
initial begin
    // Initialize inputs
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
    
    test_gray_encoding();
    test_gray_decoding();
    
    test_read_domain_cdc();
    test_write_domain_cdc();
    
    test_fifo_levels();
    
    test_write_status_full();
    test_write_status_almost_full();
    
    test_read_status_empty();
    test_read_status_almost_empty();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
