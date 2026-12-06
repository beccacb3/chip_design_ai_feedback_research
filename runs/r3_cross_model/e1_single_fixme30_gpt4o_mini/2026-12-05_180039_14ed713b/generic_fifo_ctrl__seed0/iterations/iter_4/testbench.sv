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
        wrst_n = 1;
        rrst_n = 1;

        // Test writing to FIFO
        test_write_fifo();
        
        // Test reading from FIFO
        test_read_fifo();

        // Test full condition
        test_fifo_full();

        // Test empty condition
        test_fifo_empty();

        // Test almost full condition
        test_fifo_almost_full();

        // Test almost empty condition
        test_fifo_almost_empty();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to write to FIFO
    task test_write_fifo;
        integer i;
        begin
            for (i = 0; i < RAM_DEPTH; i++) begin
                @(posedge wclk);
                wen = 1;
                // Wait for one clock cycle to allow DUT to process
                @(posedge wclk);
                // Check if FIFO is not full
                if (wfull) begin
                    $fatal(1, "FAIL: FIFO should not be full when writing.");
                end
                @(posedge wclk);
                wen = 0;
                // Wait for one clock cycle to allow DUT to process
                @(posedge wclk);
            end
            // Check if FIFO is full after writing
            @(posedge wclk);
            if (!wfull) begin
                $fatal(1, "FAIL: FIFO should be full after writing all data.");
            end
        end
    endtask

    // Task to read from FIFO
    task test_read_fifo;
        begin
            while (!rempty) begin
                @(posedge rclk);
                ren = 1;
                @(posedge rclk);
                ren = 0;
            end
            // Check if FIFO is empty after reading all data
            @(posedge rclk);
            if (!rempty) begin
                $fatal(1, "FAIL: FIFO should be empty after reading all data.");
            end
        end
    endtask

    // Task to test FIFO full condition
    task test_fifo_full;
        begin
            // Fill FIFO
            test_write_fifo();
            // Attempt to write when full
            @(posedge wclk);
            wen = 1;
            // Wait for one clock cycle to allow DUT to process
            @(posedge wclk);
            if (!wfull) begin
                $fatal(1, "FAIL: FIFO should be full, cannot write.");
            end
            @(posedge wclk);
            wen = 0;
        end
    endtask

    // Task to test FIFO empty condition
    task test_fifo_empty;
        begin
            // Read FIFO until empty
            test_read_fifo();
            // Attempt to read when empty
            @(posedge rclk);
            ren = 1;
            // Wait for one clock cycle to allow DUT to process
            @(posedge rclk);
            if (!rempty) begin
                $fatal(1, "FAIL: FIFO should be empty, cannot read.");
            end
            @(posedge rclk);
            ren = 0;
        end
    endtask

    // Task to test FIFO almost full condition
    task test_fifo_almost_full;
        integer i;
        begin
            // Fill FIFO to almost full
            for (i = 0; i < ALMOST_FULL_THRESH; i++) begin
                @(posedge wclk);
                wen = 1;
                @(posedge wclk);
                wen = 0;
                // Wait for one clock cycle to allow DUT to process
                @(posedge wclk);
            end
            // Check almost full condition
            @(posedge wclk);
            if (!walmost_full) begin
                $fatal(1, "FAIL: FIFO should be almost full.");
            end
        end
    endtask

    // Task to test FIFO almost empty condition
    task test_fifo_almost_empty;
        integer i;
        begin
            // Fill FIFO to ensure we have enough data
            test_write_fifo();
            // Read FIFO to almost empty
            for (i = 0; i < ALMOST_EMPTY_THRESH - 1; i++) begin
                @(posedge rclk);
                ren = 1;
                @(posedge rclk);
                ren = 0;
                // Wait for one clock cycle to allow DUT to process
                @(posedge rclk);
            end
            // Check almost empty condition
            @(posedge rclk);
            if (!ralmost_empty) begin
                $fatal(1, "FAIL: FIFO should be almost empty.");
            end
        end
    endtask

endmodule
