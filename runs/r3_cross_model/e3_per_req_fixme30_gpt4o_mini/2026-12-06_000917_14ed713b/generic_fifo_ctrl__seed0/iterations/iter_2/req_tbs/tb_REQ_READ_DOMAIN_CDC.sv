module tb_REQ_READ_DOMAIN_CDC;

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
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain synchronization registers not cleared on reset");
        end

        // Release read reset
        rrst_n = 1;
        #10; // Wait for clock edge

        // Simulate write operations
        wen = 1; // Enable write
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            if (wfull) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be full during writes");
            end
        end
        wen = 0; // Disable write

        // Wait for write pointer to settle
        #10;

        // Check write pointer crossing
        @(posedge rclk);
        if (dut.wr_gray_meta !== dut.wr_gray_sync) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer not synchronized correctly");
        end

        // Simulate read operations
        ren = 1; // Enable read
        #10; // Wait for a clock cycle to ensure FIFO is ready
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(posedge rclk);
            if (rempty) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be empty during reads");
            end
        end
        ren = 0; // Disable read

        // Final checks
        @(posedge rclk);
        if (dut.rd_gray_reg !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain synchronization register not cleared after read reset");
        end

        // If all checks pass
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule
