module tb_REQ_WRITE_CONTROL;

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
        
        // Check write reset behavior
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared on reset.");
        end
        
        // Test accepted write
        wen = 1; // Enable write
        #10; // Wait for a clock edge
        if (mem_wen !== 1 || mem_waddr !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed on first write.");
        end
        
        // Test write pointer increment
        #10; // Wait for another clock edge
        if (mem_wen !== 1 || mem_waddr !== 2) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not increment correctly.");
        end
        
        // Test blocked full write
        // Fill the FIFO to full
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            #10; // Wait for clock edge
            if (mem_wen !== 1 || mem_waddr !== (i + 3)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed during filling.");
            end
        end
        
        // Now the FIFO should be full
        if (wfull !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO should be full.");
        end
        
        // Attempt to write when full
        #10; // Wait for clock edge
        wen = 1; // Try to write again
        #10; // Wait for clock edge
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write should be disabled when FIFO is full.");
        end
        
        // Test write disabled
        wen = 0; // Disable write
        #10; // Wait for clock edge
        if (mem_wen !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be low when wen is low.");
        end
        
        // Test write pointer wrap
        wrst_n = 0; // Assert reset
        #10; // Wait for a clock edge
        wrst_n = 1; // Deassert reset
        wen = 1; // Enable write
        
        // Fill FIFO again
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (mem_wen !== 1 || mem_waddr !== (i % RAM_DEPTH)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap correctly.");
            end
        end
        
        // Final check
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer should wrap back to zero.");
        end
        
        // If all checks pass
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
