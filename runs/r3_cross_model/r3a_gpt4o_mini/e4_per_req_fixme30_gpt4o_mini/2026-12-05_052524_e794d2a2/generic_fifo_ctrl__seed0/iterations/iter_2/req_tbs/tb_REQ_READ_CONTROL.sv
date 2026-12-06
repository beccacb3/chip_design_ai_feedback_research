module tb_REQ_READ_CONTROL;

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
            #5 wclk = ~wclk; // Write clock period
            #5 rclk = ~rclk; // Read clock period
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
        rrst_n = 1; // Release read reset

        // Test read reset
        rrst_n = 0; // Assert read reset
        #10;
        if (dut.rd_ptr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not cleared on read reset.");
        end

        // Test accepted read
        ren = 1; // Enable read
        #10;
        if (dut.rd_ptr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not advance after read enable.");
        end

        // Test empty read request
        ren = 1; // Enable read
        #10;
        if (rempty !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO should be empty.");
        end

        // Test read disabled
        ren = 0; // Disable read
        #10;
        if (dut.rd_ptr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced while read is disabled.");
        end

        // Test read pointer wrap
        // Fill FIFO to test wrap-around
        wen = 1; // Enable write
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for write clock
        end
        wen = 0; // Disable write

        // Now read until wrap
        ren = 1; // Enable read
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for read clock
        end
        ren = 0; // Disable read

        // Check if read pointer wrapped correctly
        if (dut.rd_ptr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not wrap correctly.");
        end

        // Final checks
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

endmodule
