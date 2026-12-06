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
    
    // Instantiate the DUT
    generic_fifo_ctrl dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(), // Not used in this test
        .rrst_n(), // Not used in this test
        .ren(1'b0), // Not used in this test
        .rempty(), // Not used in this test
        .ralmost_empty(), // Not used in this test
        .mem_ren(), // Not used in this test
        .mem_raddr() // Not used in this test
    );

    // Clock generation
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Initialize signals
        wrst_n = 0; // Assert reset
        wen = 0; // Disable write initially
        #10; // Wait for a clock edge
        wrst_n = 1; // Deassert reset
        #10; // Wait for a clock edge to allow DUT to settle
        
        // Check write reset behavior
        if (mem_waddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared on reset."); end
        end
        
        // Test accepted write
        wen = 1; // Enable write
        #10; // Wait for a clock edge
        if (mem_wen !== 1 || mem_waddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write not accepted when FIFO is not full."); end
        end
        
        // Test blocked full write
        // Fill FIFO to full condition
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            #10; // Wait for clock edge
            if (mem_wen !== 1 || mem_waddr !== (i + 1)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write not accepted during filling."); end
            end
        end
        
        // Now the FIFO should be full
        #10; // Wait for clock edge
        if (wfull !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO should be full."); end
        end
        
        // Attempt to write when full
        #10; // Wait for clock edge
        if (mem_wen !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write should be disabled when FIFO is full."); end
        end
        
        // Test write disabled
        wen = 0; // Disable write
        #10; // Wait for clock edge
        if (mem_wen !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be low when wen is low."); end
        end
        
        // Test write pointer wrap
        wrst_n = 0; // Assert reset
        #10; // Wait for a clock edge
        wrst_n = 1; // Deassert reset
        #10; // Wait for a clock edge to allow DUT to settle
        wen = 1; // Enable write
        
        // Fill FIFO to wrap around
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (mem_wen !== 1 || mem_waddr !== (i % RAM_DEPTH)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap correctly."); end
            end
        end
        
        // Final check
        #10; // Wait for clock edge
        if (mem_waddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer should be back to zero after wrap."); end
        end
        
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

    // Test procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Release resets
        #10;
        wrst_n = 1;
        rrst_n = 1;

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

        // If all tests pass
        $display("PASS: [REQ_READ_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test read reset
    task test_read_reset();
        // Assert read reset
        rrst_n = 0;
        #10; // Wait for a clock edge
        rrst_n = 1;
        #10; // Wait for a clock edge

        // Check if read pointer is reset (should be 0)
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not reset to zero on read reset."); end
        end
    endtask

    // Task to test accepted read
    task test_accepted_read();
        // Write some data first (simulate write enable)
        wen = 1;
        #10; // Allow some time for write
        wen = 0;

        // Now perform a read
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer is incremented
        if (mem_raddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not incremented on accepted read."); end
        end
    endtask

    // Task to test empty read request
    task test_empty_read_request();
        // Ensure FIFO is empty
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer does not increment
        if (mem_raddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced on empty read request."); end
        end
    endtask

    // Task to test read disabled
    task test_read_disabled();
        // Disable read
        ren = 0;
        #10; // Allow some time

        // Attempt to read
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer does not increment
        if (mem_raddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced when read is disabled."); end
        end
    endtask

    // Task to test read pointer wrap
    task test_read_pointer_wrap();
        // Fill FIFO to wrap around
        wen = 1;
        #10; // Allow write
        wen = 0;

        // Read until wrap
        ren = 1;
        #10; // Allow read
        ren = 0;

        // Read again to wrap
        ren = 1;
        #10; // Allow read
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer wraps correctly
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not wrap correctly."); end
        end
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
            @(posedge wclk); // Wait for the next clock edge to sample
            wen = 1; // Assert write enable before the next clock edge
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
            @(posedge rclk); // Wait for the next clock edge to sample
            ren = 1; // Assert read enable before the next clock edge
        end
        ren = 0; // Disable read
    endtask

    // Task to check Gray encoding
    task check_gray_encoding(input [AWIDTH:0] addr, input [AWIDTH:0] expected_gray, string reason);
        if (addr !== expected_gray) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Expected Gray code %0b, got %0b for %s", expected_gray, addr, reason); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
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

    // Instantiate the DUT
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

        // Test Gray code conversion for write
        test_write_gray_zero();
        test_write_gray_nonzero();
        
        // Test Gray code conversion for read
        test_read_gray_zero();
        test_read_gray_nonzero();

        // End simulation
        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test write gray code zero
    task test_write_gray_zero();
        // Wait for the FIFO to be empty
        @(posedge wclk);
        if (!rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should be empty before writing."); end
        end
        
        // Write operation
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        
        if (mem_waddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 0 for first write."); end
        end
    endtask

    // Task to test write gray code non-zero
    task test_write_gray_nonzero();
        // Wait for the FIFO to be empty
        @(posedge wclk);
        if (!rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should be empty before writing."); end
        end
        
        // Write operation
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        
        if (mem_waddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 1 for second write."); end
        end
    endtask

    // Task to test read gray code zero
    task test_read_gray_zero();
        // Fill FIFO with one write
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle

        // Wait for FIFO to not be empty
        @(posedge rclk);
        if (rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should not be empty before reading."); end
        end

        // Read operation
        ren = 1;
        @(posedge rclk);
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be 0 for first read."); end
        end
        ren = 0;
    endtask

    // Task to test read gray code non-zero
    task test_read_gray_nonzero();
        // Fill FIFO with two writes
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle

        // Wait for FIFO to not be empty
        @(posedge rclk);
        if (rempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should not be empty before reading."); end
        end

        // Read operation
        ren = 1;
        @(posedge rclk);
        @(posedge rclk); // Wait for the next clock edge to settle
        if (mem_raddr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be 1 for second read."); end
        end
        ren = 0;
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

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset
        #10;

        // Check read domain reset
        rrst_n = 0; // Assert read reset
        #10; // Wait for clock edge
        if (dut.rd_gray_reg !== 0 || dut.wr_gray_meta !== 0 || dut.wr_gray_sync !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain synchronization registers not cleared on reset"); end
        end

        // Release read reset
        rrst_n = 1;
        #10; // Wait for clock edge

        // Simulate write operations
        wen = 1; // Enable write
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            if (wfull) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be full during writes"); end
            end
        end
        wen = 0; // Disable write

        // Wait for write pointer to settle
        #10;

        // Check write pointer crossing
        @(posedge rclk);
        if (dut.wr_gray_meta !== dut.wr_gray_sync) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer not synchronized correctly"); end
        end

        // Simulate read operations
        ren = 1; // Enable read
        #10; // Wait for a clock cycle to ensure FIFO is ready
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge rclk);
            if (rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be empty during reads"); end
            end
        end
        ren = 0; // Disable read

        // Final checks
        @(posedge rclk);
        if (dut.rd_gray_reg !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain synchronization register not cleared after read reset"); end
        end

        // If all checks pass
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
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

        // Apply reset
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset

        // Test write domain reset
        test_write_domain_reset();

        // Test read pointer crossing
        test_read_pointer_crossing();

        // Test read pointer settled
        test_read_pointer_settled();

        // End simulation
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test write domain reset
    task test_write_domain_reset();
        // Assert reset
        wrst_n = 0;
        #10; // Wait for a clock edge
        wrst_n = 1;
        #10; // Wait for synchronization to settle

        // Check synchronization registers are cleared
        if (dut.wr_gray_reg !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on reset"); end
        if (dut.rd_gray_meta !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on reset"); end
        if (dut.rd_gray_sync !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on reset"); end
    endtask

    // Task to test read pointer crossing
    task test_read_pointer_crossing();
        // Write some data
        wen = 1;
        #10; // Allow some time for write
        wen = 0;

        // Wait for a clock edge
        @(posedge wclk);
        
        // Check if read pointer is updated correctly
        ren = 1; // Enable read
        #10; // Allow some time for read
        ren = 0;

        // Check if read pointer has crossed
        if (dut.rd_gray_sync !== dut.wr_gray_reg) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Read pointer did not cross correctly"); end
    endtask

    // Task to test read pointer settled
    task test_read_pointer_settled();
        // Allow some time for the read pointer to settle
        #20;

        // Check if the read pointer is stable
        if (dut.rempty !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Read pointer not settled correctly, rempty should be 0"); end
    endtask

endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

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
            #10; // Wait for a clock cycle
        end
        wen = 0;
        #10; // Wait for status signals to settle

        // Check FIFO full status
        if (!wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be full."); end
        end
        
        // Additional wait to ensure walmost_full is settled
        #10; 

        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full when full."); end
        end
    endtask

    // Task to test FIFO not full condition
    task test_fifo_not_full();
        // Reset and write one less than full
        wrst_n = 0; // Assert reset
        #10;
        wrst_n = 1; // Deassert reset
        wen = 1;
        #10; // Write one item
        wen = 0;
        #10; // Wait for status signals to settle

        // Check FIFO not full status
        if (wfull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be full."); end
        end
        if (!walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be almost full."); end
        end
    endtask

    // Task to test almost full boundary condition
    task test_almost_full_boundary();
        integer i;
        // Reset and fill FIFO to almost full
        wrst_n = 0; // Assert reset
        #10;
        wrst_n = 1; // Deassert reset
        for (i = 0; i < ALMOST_FULL_THRESH + 1; i++) begin
            wen = 1;
            #10; // Wait for a clock cycle
        end
        wen = 0;
        #10; // Wait for status signals to settle

        // Check almost full status
        if (!walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be almost full at boundary."); end
        end
    endtask

    // Task to test below almost full condition
    task test_below_almost_full();
        // Reset and write below almost full
        wrst_n = 0; // Assert reset
        #10;
        wrst_n = 1; // Deassert reset
        wen = 1;
        #10; // Write one item
        wen = 0;
        #10; // Wait for status signals to settle

        // Check below almost full status
        if (walmost_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full."); end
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
        // Reset the DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;

        // Test scenarios
        test_fifo_empty();
        test_fifo_not_empty();
        test_almost_empty_boundary();
        test_above_almost_empty();

        $display("PASS: [REQ_READ_STATUS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test FIFO empty condition
    task test_fifo_empty;
        begin
            // Ensure FIFO is empty
            @(posedge rclk);
            ren = 1; // Attempt to read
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
            @(posedge wclk);
            wen = 1; // Enable write
            #1; // Wait for one time unit
            @(posedge wclk);
            wen = 0; // Disable write

            // Check rempty and ralmost_empty after writing
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (rempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be empty."); end
            end
            if (!ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be almost empty."); end
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test almost empty boundary condition
    task test_almost_empty_boundary;
        begin
            // Fill FIFO to almost empty threshold
            for (int i = 0; i < ALMOST_EMPTY_THRESH; i++) begin
                @(posedge wclk);
                wen = 1; // Enable write
                #1; // Wait for one time unit
                @(posedge wclk);
                wen = 0; // Disable write
            end

            // Check ralmost_empty
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (!ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be almost empty."); end
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test above almost empty condition
    task test_above_almost_empty;
        begin
            // Write one more item to exceed almost empty threshold
            @(posedge wclk);
            wen = 1; // Enable write
            #1; // Wait for one time unit
            @(posedge wclk);
            wen = 0; // Disable write

            // Check ralmost_empty
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (ralmost_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty."); end
            end
            ren = 0; // Stop reading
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
