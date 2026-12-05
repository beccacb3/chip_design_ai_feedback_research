module tb_REQ_WRITE_DOMAIN_CDC;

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

        // Reset write domain
        #10;
        wrst_n = 1; // Release reset
        #10;

        // Check write domain reset behavior
        if (dut.wr_gray_reg !== 0 || dut.rd_gray_meta !== 0 || dut.rd_gray_sync !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write domain synchronization registers not cleared on reset");
        end

        // Enable write operation
        wen = 1;

        // Write some data to update the gray registers
        repeat (4) @(posedge wclk);
        if (dut.wr_gray_reg === 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not updated after write operation");
        end

        // Check read pointer crossing
        @(posedge wclk);
        // Simulate read domain reset
        rrst_n = 0;
        #10;
        rrst_n = 1; // Release read reset
        #10;

        // Check if read pointer is cleared after reset
        if (dut.rd_gray_meta !== 0 || dut.rd_gray_sync !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer not cleared after read domain reset");
        end

        // Allow some time for synchronization to settle
        repeat (2) @(posedge rclk); // Wait for synchronization to settle

        // Check if read pointer is updated after synchronization
        if (dut.rd_gray_meta === 0 || dut.rd_gray_sync === 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer not updated after synchronization");
        end

        // Final checks
        #10;
        if (dut.wr_gray_reg === 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg should not be zero after writes");
        end

        // If all checks pass
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

endmodule
