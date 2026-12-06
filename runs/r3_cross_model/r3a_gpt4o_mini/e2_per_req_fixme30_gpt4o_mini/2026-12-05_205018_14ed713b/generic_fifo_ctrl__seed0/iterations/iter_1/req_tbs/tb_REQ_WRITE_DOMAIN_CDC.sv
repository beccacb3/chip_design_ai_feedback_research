module tb_REQ_WRITE_DOMAIN_CDC;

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
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write domain synchronization registers not cleared on reset");
        end

        // Write some data
        wen = 1;
        #10; // Allow some time for the write operation
        wen = 0;

        // Allow time for the DUT to update the synchronization registers
        #10; // Wait for one clock cycle after write

        // Check synchronization registers after write
        if (dut.wr_gray_reg === 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg should be updated after write");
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
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta should be updated after read");
        end

        // Final checks
        if (dut.rd_gray_sync === 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync should be updated after read");
        end

        // If all checks pass
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

endmodule
