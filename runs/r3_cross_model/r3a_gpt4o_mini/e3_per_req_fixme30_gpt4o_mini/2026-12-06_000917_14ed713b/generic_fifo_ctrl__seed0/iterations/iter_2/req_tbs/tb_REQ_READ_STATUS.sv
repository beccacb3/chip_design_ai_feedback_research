module tb_REQ_READ_STATUS;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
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
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH)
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

    // Reset and stimulus generation
    initial begin
        // Reset the DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;

        // Test scenarios
        test_fifo_empty();
        test_fifo_not_empty();
        test_almost_empty_boundary();
        test_above_almost_empty();

        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end

    // Task to test FIFO empty condition
    task test_fifo_empty;
        begin
            // Ensure FIFO is empty
            @(posedge rclk);
            ren = 1; // Attempt to read
            if (!rempty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be empty.");
            end
            if (ralmost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty.");
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test FIFO not empty condition
    task test_fifo_not_empty;
        begin
            // Write data to FIFO
            @(posedge wclk);
            wen = 1; // Enable write
            #1; // Wait for one time unit
            @(posedge wclk);
            wen = 0; // Disable write

            // Check rempty and ralmost_empty after writing
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (rempty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be empty.");
            end
            if (!ralmost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be almost empty.");
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test almost empty boundary condition
    task test_almost_empty_boundary;
        begin
            // Fill FIFO to almost empty threshold
            for (int i = 0; i < ALMOST_EMPTY_THRESH; i++) begin
                @(posedge wclk);
                wen = 1; // Enable write
                #1; // Wait for one time unit
                @(posedge wclk);
                wen = 0; // Disable write
            end

            // Check ralmost_empty
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (!ralmost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should be almost empty.");
            end
            ren = 0; // Stop reading
        end
    endtask

    // Task to test above almost empty condition
    task test_above_almost_empty;
        begin
            // Write one more item to exceed almost empty threshold
            @(posedge wclk);
            wen = 1; // Enable write
            #1; // Wait for one time unit
            @(posedge wclk);
            wen = 0; // Disable write

            // Check ralmost_empty
            @(posedge rclk);
            ren = 1; // Attempt to read
            #1; // Wait for one time unit for status to settle
            if (ralmost_empty) begin
                $fatal(1, "FAIL: [REQ_READ_STATUS] FIFO should not be almost empty.");
            end
            ren = 0; // Stop reading
        end
    endtask

endmodule
