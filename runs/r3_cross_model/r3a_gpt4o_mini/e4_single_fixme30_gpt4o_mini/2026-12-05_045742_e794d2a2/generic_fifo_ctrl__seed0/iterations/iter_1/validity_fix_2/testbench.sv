module tb_generic_fifo_ctrl;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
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

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset
        #10;

        // Test write control
        test_write_control();
        // Test read control
        test_read_control();
        // Test gray encoding
        test_gray_encoding();
        // Test gray decoding
        test_gray_decoding();
        // Test FIFO levels
        test_fifo_levels();
        // Test write status
        test_write_status();
        // Test read status
        test_read_status();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test write control
    task test_write_control();
        // Reset write pointer
        wrst_n = 0; #10; wrst_n = 1; #10;
        if (mem_waddr !== 0) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer not reset to zero");

        // Write data
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (wfull) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: FIFO should not be full");
            if (mem_wen !== 1) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Memory write enable should be asserted");
            if (mem_waddr !== i) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Memory write address mismatch");
        end

        // Attempt to write when full
        wen = 1; #10;
        if (!wfull) $fatal(1, "[REQ_WRITE_CONTROL] FAIL: FIFO should be full now");
        wen = 0; #10;
    endtask

    // Task to test read control
    task test_read_control();
        // Reset read pointer
        rrst_n = 0; #10; rrst_n = 1; #10;
        if (mem_raddr !== 0) $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer not reset to zero");

        // Read data
        ren = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (rempty) $fatal(1, "[REQ_READ_CONTROL] FAIL: FIFO should not be empty");
            if (mem_ren !== 1) $fatal(1, "[REQ_READ_CONTROL] FAIL: Memory read enable should be asserted");
            if (mem_raddr !== i) $fatal(1, "[REQ_READ_CONTROL] FAIL: Memory read address mismatch");
        end

        // Attempt to read when empty
        ren = 1; #10;
        if (!rempty) $fatal(1, "[REQ_READ_CONTROL] FAIL: FIFO should be empty now");
        ren = 0; #10;
    endtask

    // Task to test gray encoding
    task test_gray_encoding();
        // Check gray encoding for write pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (dut.wr_ptr !== i) begin
                if (dut.wr_gray !== (i ^ (i >> 1))) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Write pointer gray encoding mismatch");
            end
        end

        // Check gray encoding for read pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (dut.rd_ptr !== i) begin
                if (dut.rd_gray !== (i ^ (i >> 1))) $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Read pointer gray encoding mismatch");
            end
        end
    endtask

    // Task to test gray decoding
    task test_gray_decoding();
        // Check gray decoding for write pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (dut.wr_gray_sync !== (dut.wr_gray)) begin
                if (dut.wr_ptr !== (dut.wr_gray_sync ^ (dut.wr_gray_sync >> 1))) $fatal(1, "[REQ_GRAY_DECODING] FAIL: Write pointer gray decoding mismatch");
            end
        end

        // Check gray decoding for read pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (dut.rd_gray_sync !== (dut.rd_gray)) begin
                if (dut.rd_ptr !== (dut.rd_gray_sync ^ (dut.rd_gray_sync >> 1))) $fatal(1, "[REQ_GRAY_DECODING] FAIL: Read pointer gray decoding mismatch");
            end
        end
    endtask

    // Task to test FIFO levels
    task test_fifo_levels();
        // Check FIFO levels
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (dut.wck_level !== (dut.wr_ptr - dut.rd_ptr)) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Write FIFO level mismatch");
            if (dut.rck_level !== (dut.rd_ptr - dut.wr_ptr)) $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Read FIFO level mismatch");
        end
    endtask

    // Task to test write status
    task test_write_status();
        // Check full and almost full status
        for (int i = 0; i <= RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (i == RAM_DEPTH) begin
                if (!wfull) $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be full");
            end else if (i >= ALMOST_FULL_THRESH) begin
                if (!walmost_full) $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be almost full");
            end else begin
                if (walmost_full) $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should not be almost full");
            end
        end
    endtask

    // Task to test read status
    task test_read_status();
        // Check empty and almost empty status
        for (int i = 0; i <= RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (i == 0) begin
                if (!rempty) $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be empty");
            end else if (i <= ALMOST_EMPTY_THRESH) begin
                if (!ralmost_empty) $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be almost empty");
            end else begin
                if (ralmost_empty) $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should not be almost empty");
            end
        end
    endtask

endmodule
