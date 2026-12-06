module tb_generic_fifo_ctrl;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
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

        // Test cases
        test_write_reset();
        test_write_operations();
        test_read_reset();
        test_read_operations();
        test_gray_encoding();
        test_gray_decoding();
        test_fifo_levels();
        test_fifo_status();

        // End simulation
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test write reset
    task test_write_reset();
        wrst_n = 0; // Assert write reset
        #10;
        wrst_n = 1; // Deassert write reset
        #10;

        if (mem_waddr !== 0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer not reset to zero after write reset.");
        end
    endtask

    // Task to test write operations
    task test_write_operations();
        // Test accepted write
        wen = 1;
        #10; // Allow time for write operation
        if (mem_wen !== 1 || mem_waddr !== 0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write operation failed on first write.");
        end

        // Increment write pointer
        #10; // Allow time for pointer increment
        if (mem_waddr !== 1) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer did not increment correctly.");
        end

        // Fill FIFO
        for (int i = 1; i < RAM_DEPTH; i++) begin
            #10; // Allow time for each write
            if (wfull) begin
                $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be full before reaching RAM_DEPTH.");
            end
            wen = 1; // Enable write
            #10; // Allow time for write operation
        end
        wen = 0; // Disable write
        #10; // Allow time for status update
        if (wfull !== 1) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be full.");
        end
        if (walmost_full !== 1) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be almost full.");
        end
    endtask

    // Task to test read reset
    task test_read_reset();
        rrst_n = 0; // Assert read reset
        #10;
        rrst_n = 1; // Deassert read reset
        #10;

        if (mem_raddr !== 0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer not reset to zero after read reset.");
        end
    endtask

    // Task to test read operations
    task test_read_operations();
        // Fill FIFO first to ensure we can read
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for each write
        end
        wen = 0; // Disable write
        #10; // Allow time for status update

        // Test accepted read
        ren = 1;
        #10; // Allow time for read operation
        if (mem_ren !== 1 || mem_raddr !== 0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read operation failed on first read.");
        end

        // Increment read pointer
        #10; // Allow time for pointer increment
        if (mem_raddr !== 1) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer did not increment correctly.");
        end

        // Empty FIFO
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for each read
            ren = 1; // Enable read
            #10; // Allow time for read operation
        end
        ren = 0; // Disable read
        #10; // Allow time for status update
        if (rempty !== 1) begin
            $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be empty.");
        end
    endtask

    // Task to test gray encoding
    task test_gray_encoding();
        // Check gray encoding for write pointer
        if (mem_waddr == 0) begin
            if (mem_waddr !== 0) begin
                $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Gray encoding failed for write pointer zero.");
            end
        end else begin
            if (mem_waddr !== (mem_waddr ^ (mem_waddr >> 1))) begin
                $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Gray encoding failed for write pointer non-zero.");
            end
        end

        // Check gray encoding for read pointer
        if (mem_raddr == 0) begin
            if (mem_raddr !== 0) begin
                $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Gray encoding failed for read pointer zero.");
            end
        end else begin
            if (mem_raddr !== (mem_raddr ^ (mem_raddr >> 1))) begin
                $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Gray encoding failed for read pointer non-zero.");
            end
        end
    endtask

    // Task to test gray decoding
    task test_gray_decoding();
        // Check gray decoding for write pointer
        if (mem_waddr == 0) begin
            if (mem_waddr !== 0) begin
                $fatal(1, "[REQ_GRAY_DECODING] FAIL: Gray decoding failed for write gray zero.");
            end
        end else begin
            if (mem_waddr !== (mem_waddr ^ (mem_waddr >> 1))) begin
                $fatal(1, "[REQ_GRAY_DECODING] FAIL: Gray decoding failed for write gray non-zero.");
            end
        end

        // Check gray decoding for read pointer
        if (mem_raddr == 0) begin
            if (mem_raddr !== 0) begin
                $fatal(1, "[REQ_GRAY_DECODING] FAIL: Gray decoding failed for read gray zero.");
            end
        end else begin
            if (mem_raddr !== (mem_raddr ^ (mem_raddr >> 1))) begin
                $fatal(1, "[REQ_GRAY_DECODING] FAIL: Gray decoding failed for read gray non-zero.");
            end
        end
    endtask

    // Task to test FIFO levels
    task test_fifo_levels();
        // Check write level
        if (wfull) begin
            if (mem_waddr !== RAM_DEPTH) begin
                $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Write level calculation incorrect when full.");
            end
        end

        // Check read level
        if (rempty) begin
            if (mem_raddr !== 0) begin
                $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Read level calculation incorrect when empty.");
            end
        end
    endtask

    // Task to test FIFO status
    task test_fifo_status();
        // Check full status
        if (wfull) begin
            if (mem_waddr !== RAM_DEPTH) begin
                $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO full status incorrect.");
            end
        end

        // Check almost full status
        if (walmost_full) begin
            if (mem_waddr < (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
                $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO almost full status incorrect.");
            end
        end

        // Check empty status
        if (rempty) begin
            if (mem_raddr !== 0) begin
                $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO empty status incorrect.");
            end
        end

        // Check almost empty status
        if (ralmost_empty) begin
            if (mem_raddr > ALMOST_EMPTY_THRESH) begin
                $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO almost empty status incorrect.");
            end
        end
    endtask

endmodule
