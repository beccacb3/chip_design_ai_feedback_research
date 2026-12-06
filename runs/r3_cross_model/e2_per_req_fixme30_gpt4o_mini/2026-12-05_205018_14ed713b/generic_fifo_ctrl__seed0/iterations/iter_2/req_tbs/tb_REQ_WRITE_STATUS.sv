module tb_REQ_WRITE_STATUS;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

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
    generic_fifo_ctrl dut (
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
        forever #5 wclk = ~wclk; // 10 time units period
    end

    initial begin
        rclk = 0;
        forever #7 rclk = ~rclk; // 14 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #10;
        wrst_n = 1;
        rrst_n = 1;
        #20; // Allow time for reset to settle

        // Test scenarios
        test_fifo_full();
        test_fifo_not_full();
        test_almost_full_boundary();
        test_below_almost_full();

        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end

    // Task to test FIFO full condition
    task test_fifo_full();
        integer i;
        // Fill the FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check full status
        if (!wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be full.");
        end
        // Check almost full status
        if (walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full when full.");
        end
    endtask

    // Task to test FIFO not full condition
    task test_fifo_not_full();
        // Reset FIFO
        wen = 0;
        #10;

        // Check not full status
        if (wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be full after reset.");
        end
        if (walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full after reset.");
        end
    endtask

    // Task to test almost full boundary condition
    task test_almost_full_boundary();
        integer i;
        // Fill FIFO to almost full
        for (i = 0; i < ALMOST_FULL_THRESH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check almost full status
        if (!walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be almost full at threshold.");
        end
    endtask

    // Task to test below almost full condition
    task test_below_almost_full();
        integer i;
        // Reset FIFO
        wen = 0;
        #10;

        // Fill FIFO to below almost full
        for (i = 0; i < ALMOST_FULL_THRESH - 1; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
        end
        wen = 0;
        #10; // Allow time for status signals to settle

        // Check below almost full status
        if (walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should not be almost full below threshold.");
        end
    endtask

endmodule
