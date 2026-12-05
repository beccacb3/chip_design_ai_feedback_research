module tb_REQ_READ_DOMAIN_CDC;
    // Parameters matching DUT defaults
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH-2;

    // DUT signals
    reg wclk, wrst_n, wen;
    wire wfull, walmost_full, mem_wen;
    wire [AWIDTH:0] mem_waddr;
    reg rclk, rrst_n, ren;
    wire rempty, ralmost_empty, mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Internal signals for checking (hierarchical references)
    // These are used to observe internal synchronization registers
    logic [AWIDTH:0] rd_gray_reg, wr_gray_meta, wr_gray_sync;
    logic [AWIDTH:0] wr_gray_reg, rd_gray_meta, rd_gray_sync;
    logic [AWIDTH:0] wr_ptr, rd_ptr;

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

    // Monitor internal signals
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rd_gray_reg = 0;
            wr_gray_meta = 0;
            wr_gray_sync = 0;
        end else begin
            rd_gray_reg = dut.rd_gray_reg;
            wr_gray_meta = dut.wr_gray_meta;
            wr_gray_sync = dut.wr_gray_sync;
        end
    end

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wr_gray_reg = 0;
            rd_gray_meta = 0;
            rd_gray_sync = 0;
        end else begin
            wr_gray_reg = dut.wr_gray_reg;
            rd_gray_meta = dut.rd_gray_meta;
            rd_gray_sync = dut.rd_gray_sync;
        end
    end

    // Task to check reset behavior
    task check_read_reset;
        begin
            // Assert read reset
            rrst_n = 0;
            #20;
            if (rd_gray_reg !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not cleared on read reset");
            if (wr_gray_meta !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not cleared on read reset");
            if (wr_gray_sync !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not cleared on read reset");
            $display("Read domain reset check passed");
        end
    endtask

    // Task to check write pointer crossing
    task check_write_pointer_crossing;
        begin
            // Deassert resets
            wrst_n = 1;
            rrst_n = 1;
            wen = 0;
            ren = 0;
            #20;

            // Write some data to advance write pointer
            wen = 1;
            @(posedge wclk);
            #1;
            wen = 0;
            #20;

            // Check that write gray code is being synchronized
            if (wr_gray_reg == 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_reg not updated after write");
            if (wr_gray_meta == 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not updated after write");
            if (wr_gray_sync == 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not updated after write");
            $display("Write pointer crossing check passed");
        end
    endtask

    // Task to check write pointer settled
    task check_write_pointer_settled;
        begin
            logic [AWIDTH:0] expected_gray;
            logic [AWIDTH:0] expected_binary;
            
            // Write multiple times to advance pointer
            wen = 1;
            repeat (3) @(posedge wclk);
            #1;
            wen = 0;
            #30; // Wait for synchronization to settle

            // Calculate expected gray code
            expected_binary = 3; // After 3 writes
            expected_gray = (expected_binary >> 1) ^ expected_binary;

            // Check synchronized value matches expected
            if (wr_gray_sync !== expected_gray) 
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync mismatch. Expected %0h, got %0h", expected_gray, wr_gray_sync);
            
            // Check rd_gray_reg captures read pointer
            if (rd_gray_reg !== 0) 
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero when no reads performed");
            
            $display("Write pointer settled check passed");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #30;

        // Test 1: Read domain reset
        check_read_reset;

        // Test 2: Write pointer crossing
        check_write_pointer_crossing;

        // Test 3: Write pointer settled
        check_write_pointer_settled;

        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #500;
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Simulation timeout");
    end

endmodule
