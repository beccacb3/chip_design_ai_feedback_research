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
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer not cleared after reset.");

        // Test accepted write
        wen = 1;
        @(posedge wclk);
        if (mem_wen !== 1 || mem_waddr !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed on first write.");

        // Check write pointer increment
        @(posedge wclk);
        if (mem_waddr !== 1) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not increment correctly.");

        // Test blocked full write
        // Fill FIFO to full
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            @(posedge wclk);
            if (mem_wen !== 1 || mem_waddr !== i + 1) 
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write operation failed during filling.");
        end

        // Now FIFO should be full
        @(posedge wclk);
        if (wfull !== 1) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] FIFO should be full.");

        // Attempt to write when full
        @(posedge wclk);
        if (mem_wen !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be disabled when FIFO is full.");

        // Test write disabled
        wen = 0;
        @(posedge wclk);
        if (mem_wen !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write enable should be disabled when wen is low.");

        // Test write pointer wrap
        wrst_n = 0; // Reset FIFO
        #10 wrst_n = 1; // Release reset
        wen = 1; // Enable write
        // Fill FIFO to test wrap
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            if (mem_wen !== 1 || mem_waddr !== (i % RAM_DEPTH)) 
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer wrap failed.");
        end

        // Final check
        @(posedge wclk);
        if (mem_waddr !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] Write pointer did not wrap back to zero.");

        // If all checks pass
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
