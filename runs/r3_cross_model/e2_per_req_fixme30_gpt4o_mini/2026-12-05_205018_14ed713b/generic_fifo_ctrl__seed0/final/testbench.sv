`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_CONTROL =====
module tb_REQ_WRITE_CONTROL;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl dut (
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
        forever #5 wclk = ~wclk; // 10 time units period
    end

    initial begin
        rclk = 0;
        forever #5 rclk = ~rclk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        wen = 0;
        rrst_n = 1;
        ren = 0;

        // Release reset
        #10 wrst_n = 1;

        // Wait for stabilization
        @(posedge wclk);
        @(posedge wclk);

        // Test write reset
        if (mem_waddr !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared after reset."); end

        // Test accepted write
        wen = 1;
        @(posedge wclk);
        if (mem_wen !== 1 || mem_waddr !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed on first write."); end

        // Check write pointer increment
        @(posedge wclk);
        if (mem_waddr !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not increment correctly."); end

        // Test blocked full write
        // Fill FIFO to full
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            @(posedge wclk);
            if (mem_wen !== 1 || mem_waddr !== i + 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed during filling."); end
        end

        // Now FIFO should be full
        @(posedge wclk);
        if (wfull !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO should be full."); end

        // Attempt to write when full
        @(posedge wclk);
        if (mem_wen !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be disabled when FIFO is full."); end

        // Test write disabled
        wen = 0;
        @(posedge wclk);
        if (mem_wen !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be disabled when wen is low."); end

        // Test write pointer wrap
        wrst_n = 0; // Reset FIFO
        #10 wrst_n = 1; // Release reset
        wen = 1; // Enable write
        // Fill FIFO to test wrap
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            if (mem_wen !== 1 || mem_waddr !== (i % RAM_DEPTH)) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer wrap failed."); end
        end

        // Final check
        @(posedge wclk);
        if (mem_waddr !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap back to zero."); end

        // If all checks pass
        $display("PASS: [REQ_WRITE_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_CONTROL =====
module tb_REQ_READ_CONTROL;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH)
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
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Test procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        #10;
        rrst_n = 1; // Release read reset

        // Test read reset
        test_read_reset();

        // Test accepted read
        test_accepted_read();

        // Test empty read request
        test_empty_read_request();

        // Test read disabled
        test_read_disabled();

        // Test read pointer wrap
        test_read_pointer_wrap();

        // End of tests
        $display("PASS: [REQ_READ_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test read reset
    task test_read_reset();
        // Assert read reset
        rrst_n = 0;
        #10;
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not cleared to zero on reset."); end
        end
        rrst_n = 1;
        #10; // Allow time for the reset to settle
    endtask

    // Task to test accepted read
    task test_accepted_read();
        // Setup FIFO with one item
        wen = 1;
        #10;
        wen = 0;
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read address not correct after accepted read."); end
        end
        ren = 0; // Disable read
        #10;
    endtask

    // Task to test empty read request
    task test_empty_read_request();
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        if (rempty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO should be empty."); end
        end
        ren = 0; // Disable read
        #10;
    endtask

    // Task to test read disabled
    task test_read_disabled();
        ren = 0; // Disable read
        #10; // Allow time for the read operation
        if (mem_ren !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Memory read enable should be low when read is disabled."); end
        end
    endtask

    // Task to test read pointer wrap
    task test_read_pointer_wrap();
        // Fill FIFO to wrap around
        for (int i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Allow time for the write operation
        end
        wen = 0;
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        for (int i = 0; i < RAM_DEPTH; i++) begin
            if (mem_raddr !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read address mismatch during wrap."); end
            end
            #10; // Allow time for the read operation
        end
        ren = 0; // Disable read
        #10;
    endtask

endmodule

// ===== Requirement Group: REQ_GRAY_ENCODING =====
module tb_REQ_GRAY_ENCODING;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl dut (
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
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Reset and stimulus generation
    initial begin
        // Reset DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;
        #10;

        // Test Gray encoding for write pointer
        test_gray_encoding_write_pointer();
        // Test Gray encoding for read pointer
        test_gray_encoding_read_pointer();

        // If all tests pass
        $display("PASS: [REQ_GRAY_ENCODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test Gray encoding of write pointer
    task test_gray_encoding_write_pointer();
        reg [AWIDTH:0] expected_gray;
        integer i;

        // Test for write pointer zero
        wen = 1;
        @(posedge wclk);
        expected_gray = 0; // 0 in Gray code is 0
        check_gray_encoding(mem_waddr, expected_gray, "write_pointer_zero");

        // Test for write pointer non-zero
        for (i = 1; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            check_gray_encoding(mem_waddr, i ^ (i >> 1), "write_pointer_nonzero");
            // Enable write for the next iteration
            wen = 1; 
            @(posedge wclk); // Wait for the next clock edge to increment
        end
        wen = 0; // Disable write
    endtask

    // Task to test Gray encoding of read pointer
    task test_gray_encoding_read_pointer();
        reg [AWIDTH:0] expected_gray;
        integer i;

        // Test for read pointer zero
        ren = 1;
        @(posedge rclk);
        expected_gray = 0; // 0 in Gray code is 0
        check_gray_encoding(mem_raddr, expected_gray, "read_pointer_zero");

        // Test for read pointer non-zero
        for (i = 1; i < RAM_DEPTH; i++) begin
            @(posedge rclk);
            check_gray_encoding(mem_raddr, i ^ (i >> 1), "read_pointer_nonzero");
            // Enable read for the next iteration
            ren = 1; 
            @(posedge rclk); // Wait for the next clock edge to increment
        end
        ren = 0; // Disable read
    endtask

    // Task to check Gray encoding
    task check_gray_encoding(input [AWIDTH:0] actual, input [AWIDTH:0] expected, string reason);
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Expected %0b, got %0b for %s", expected, actual, reason); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(0),
        .CLOCK_CROSSING(1)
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
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Reset and stimulus generation
    initial begin
        // Reset DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;
        #10;

        // Test write Gray code conversion
        test_write_gray_code_conversion();

        // Test read Gray code conversion
        test_read_gray_code_conversion();

        // End simulation
        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test write Gray code conversion
    task test_write_gray_code_conversion();
        integer i;
        reg [AWIDTH:0] expected_waddr;
        
        // Write data to FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
            expected_waddr = i ^ (i >> 1); // Gray code conversion
            #5; // Additional delay to ensure mem_waddr is stable
            if (mem_waddr !== expected_waddr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray code conversion failed. Expected: %b, Got: %b", expected_waddr, mem_waddr); end
            end
            #10; // Allow some time before next write
        end
        wen = 0; // Disable write
    endtask

    // Task to test read Gray code conversion
    task test_read_gray_code_conversion();
        integer i;
        reg [AWIDTH:0] expected_raddr;
        
        // Read data from FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            ren = 1;
            #10; // Wait for the read operation to settle
            expected_raddr = i ^ (i >> 1); // Gray code conversion
            #5; // Additional delay to ensure mem_raddr is stable
            if (mem_raddr !== expected_raddr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray code conversion failed. Expected: %b, Got: %b", expected_raddr, mem_raddr); end
            end
            #10; // Allow some time before next read
        end
        ren = 0; // Disable read
    endtask

endmodule

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT Signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // DUT Instance
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(0),
        .CLOCK_CROSSING(1),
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

    // Clock Generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Test Procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset

        // Test read domain reset
        test_read_domain_reset();

        // Test write pointer crossing
        test_write_pointer_crossing();

        // Test write pointer settled
        test_write_pointer_settled();

        // End simulation
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test read domain reset
    task test_read_domain_reset();
        // Assert read reset
        rrst_n = 0;
        #10; // Wait for a clock edge
        if (dut.rd_gray_reg !== 0 || dut.wr_gray_meta !== 0 || dut.wr_gray_sync !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain reset failed"); end
        end
        rrst_n = 1; // Release read reset
        #10; // Wait for a clock edge
    endtask

    // Task to test write pointer crossing
    task test_write_pointer_crossing();
        // Write some data
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for a clock edge
            if (wfull) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be full yet"); end
            end
        end
        wen = 0;
        #10; // Wait for a clock edge
    endtask

    // Task to test write pointer settled
    task test_write_pointer_settled();
        // Allow time for the write pointer to settle
        #20; // Increased wait time for settling
        // Check if write pointer is settled
        if (dut.mem_waddr !== (RAM_DEPTH - 1)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer did not settle correctly"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT Signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // DUT Instance
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .CLOCK_CROSSING(1) // Enable clock crossing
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

    // Clock Generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Test Procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Reset write domain
        #10;
        wrst_n = 1; // Release reset
        #10;

        // Check write domain reset behavior
        if (dut.wr_gray_reg !== 0 || dut.rd_gray_meta !== 0 || dut.rd_gray_sync !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write domain synchronization registers not cleared on reset"); end
        end

        // Write some data
        wen = 1;
        #10; // Allow some time for the write operation
        wen = 0;

        // Allow time for the DUT to update the synchronization registers
        #10; // Wait for one clock cycle after write

        // Check synchronization registers after write
        if (dut.wr_gray_reg === 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg should be updated after write"); end
        end

        // Simulate read pointer crossing
        rrst_n = 1; // Release read reset
        #10;

        // Allow some time for the read pointer to settle
        ren = 1;
        #10; // Allow some time for the read operation
        ren = 0;

        // Allow time for the DUT to update the synchronization registers
        #10; // Wait for one clock cycle after read

        // Check if read pointer has settled
        if (dut.rd_gray_meta === 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta should be updated after read"); end
        end

        // Final checks
        if (dut.rd_gray_sync === 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync should be updated after read"); end
        end

        // If all checks pass
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl dut (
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
        forever #5 wclk = ~wclk; // 10 time units period
    end

    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk; // 14 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #10;
        wrst_n = 1;
        rrst_n = 1;
        #20; // Allow time for reset to settle

        // Test scenarios
        test_fifo_full();
        test_fifo_not_full();
        test_almost_full_boundary();
        test_below_almost_full();

        $display("PASS: [REQ_WRITE_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test FIFO full condition
    task test_fifo_full();
        integer i;
        // Fill the FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check full status
        if (!wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be full."); end
        end
        // Check almost full status
        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full when full."); end
        end
    endtask

    // Task to test FIFO not full condition
    task test_fifo_not_full();
        // Reset FIFO
        wen = 0;
        #10;

        // Check not full status
        if (wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be full after reset."); end
        end
        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full after reset."); end
        end
    endtask

    // Task to test almost full boundary condition
    task test_almost_full_boundary();
        integer i;
        // Fill FIFO to almost full
        for (i = 0; i < ALMOST_FULL_THRESH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check almost full status
        if (!walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be almost full at threshold."); end
        end
    endtask

    // Task to test below almost full condition
    task test_below_almost_full();
        integer i;
        // Reset FIFO
        wen = 0;
        #10;

        // Fill FIFO to below almost full
        for (i = 0; i < ALMOST_FULL_THRESH - 1; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check below almost full status
        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full below threshold."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_EMPTY_THRESH = 1;

    // DUT Signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH)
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
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Reset and stimulus generation
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Apply reset
        #10;
        wrst_n = 1;
        rrst_n = 1;

        // Test scenarios
        test_fifo_empty();
        test_fifo_not_empty();
        test_almost_empty_boundary();
        test_above_almost_empty();

        // End simulation
        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test FIFO empty condition
    task test_fifo_empty;
        begin
            // Ensure FIFO is empty
            ren = 1; // Attempt to read
            #10;
            if (!rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be empty."); end
            end
            if (ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty."); end
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test FIFO not empty condition
    task test_fifo_not_empty;
        begin
            // Write data to FIFO
            wen = 1; // Write first item
            #10;
            wen = 0;

            // Check status after write
            ren = 1; // Attempt to read
            #10;
            if (rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be empty after write."); end
            end
            if (ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty after one write."); end
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test almost empty boundary condition
    task test_almost_empty_boundary;
        begin
            // Fill FIFO to almost empty threshold
            wen = 1; // Write first item
            #10;
            wen = 0;

            ren = 1; // Read one item
            #10;
            ren = 0;

            // Check almost empty status
            if (!ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be almost empty after reaching threshold."); end
            end
        end
    endtask

    // Task to test above almost empty condition
    task test_above_almost_empty;
        begin
            // Write data to exceed almost empty threshold
            wen = 1; // Write first item
            #10;
            wen = 0;

            wen = 1; // Write second item
            #10;
            wen = 0;

            // Check status
            ren = 1; // Attempt to read
            #10;
            ren = 0;

            if (ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty after writing more data."); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_WRITE_CONTROL u_REQ_WRITE_CONTROL();
    tb_REQ_READ_CONTROL u_REQ_READ_CONTROL();
    tb_REQ_GRAY_ENCODING u_REQ_GRAY_ENCODING();
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_WRITE_CONTROL.__req_done && u_REQ_READ_CONTROL.__req_done && u_REQ_GRAY_ENCODING.__req_done && u_REQ_GRAY_DECODING.__req_done && u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_WRITE_STATUS.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
