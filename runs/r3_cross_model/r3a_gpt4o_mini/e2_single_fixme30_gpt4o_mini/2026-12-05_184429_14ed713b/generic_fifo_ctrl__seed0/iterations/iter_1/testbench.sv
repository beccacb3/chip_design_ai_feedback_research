module tb_generic_fifo_ctrl;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_EMPTY_THRESH = 1;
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

        // Apply resets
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

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test write control
    task test_write_control();
        // Reset and check initial state
        wrst_n = 0; #10;
        wrst_n = 1; #10;

        // Check write pointer reset
        if (mem_waddr !== 0) 
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer not reset to zero");

        // Write data
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (wfull) 
                $fatal(1, "[REQ_WRITE_CONTROL] FAIL: FIFO should not be full");
            if (mem_wen !== 1) 
                $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Memory write enable should be asserted");
            if (mem_waddr !== i) 
                $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Memory write address mismatch");
        end

        // Check full status
        if (!wfull) 
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be full after writes");

        // Attempt to write when full
        wen = 1; #10;
        if (mem_wen) 
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Memory write should not be enabled when full");

        wen = 0; // Disable write
        #10;
    endtask

    // Task to test read control
    task test_read_control();
        // Reset and check initial state
        rrst_n = 0; #10;
        rrst_n = 1; #10;

        // Check read pointer reset
        if (mem_raddr !== 0) 
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer not reset to zero");

        // Read data
        ren = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (rempty) 
                $fatal(1, "[REQ_READ_CONTROL] FAIL: FIFO should not be empty");
            if (mem_ren !== 1) 
                $fatal(1, "[REQ_READ_CONTROL] FAIL: Memory read enable should be asserted");
            if (mem_raddr !== i) 
                $fatal(1, "[REQ_READ_CONTROL] FAIL: Memory read address mismatch");
        end

        // Check empty status
        if (!rempty) 
            $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be empty after reads");

        // Attempt to read when empty
        ren = 1; #10;
        if (mem_ren) 
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Memory read should not be enabled when empty");

        ren = 0; // Disable read
        #10;
    endtask

    // Task to test gray encoding
    task test_gray_encoding();
        // Check gray encoding for write pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (wen && (mem_waddr === i)) begin
                if (mem_waddr !== (i ^ (i >> 1))) 
                    $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Write pointer not correctly encoded to Gray");
            end
        end

        // Check gray encoding for read pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (ren && (mem_raddr === i)) begin
                if (mem_raddr !== (i ^ (i >> 1))) 
                    $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Read pointer not correctly encoded to Gray");
            end
        end
    endtask

    // Task to test gray decoding
    task test_gray_decoding();
        // Check gray decoding for write pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (wen && (mem_waddr === i)) begin
                if (mem_waddr !== (i ^ (i >> 1))) 
                    $fatal(1, "[REQ_GRAY_DECODING] FAIL: Write Gray code not correctly decoded to binary");
            end
        end

        // Check gray decoding for read pointer
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (ren && (mem_raddr === i)) begin
                if (mem_raddr !== (i ^ (i >> 1))) 
                    $fatal(1, "[REQ_GRAY_DECODING] FAIL: Read Gray code not correctly decoded to binary");
            end
        end
    endtask

    // Task to test FIFO levels
    task test_fifo_levels();
        // Check FIFO levels
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (wfull && (i == RAM_DEPTH)) 
                $fatal(1, "[REQ_FIFO_LEVELS] FAIL: FIFO level should be full");
            if (rempty && (i == 0)) 
                $fatal(1, "[REQ_FIFO_LEVELS] FAIL: FIFO level should be empty");
        end
    endtask

    // Task to test write status
    task test_write_status();
        // Check full and almost full status
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (i == RAM_DEPTH && !wfull) 
                $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be full");
            if (i >= (RAM_DEPTH - ALMOST_FULL_THRESH) && !walmost_full) 
                $fatal(1, "[REQ_WRITE_STATUS] FAIL: FIFO should be almost full");
        end
    endtask

    // Task to test read status
    task test_read_status();
        // Check empty and almost empty status
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Allow time for DUT to process
            if (i == 0 && !rempty) 
                $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be empty");
            if (i <= ALMOST_EMPTY_THRESH && !ralmost_empty) 
                $fatal(1, "[REQ_READ_STATUS] FAIL: FIFO should be almost empty");
        end
    endtask

endmodule
