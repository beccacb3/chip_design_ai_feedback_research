module tb_REQ_READ_DOMAIN_CDC;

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

        // Release resets
        #10;
        wrst_n = 1;
        rrst_n = 1;

        // Test read domain reset
        test_read_domain_reset();

        // Test write pointer crossing
        test_write_pointer_crossing();

        // Test write pointer settled
        test_write_pointer_settled();

        // End simulation
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

    // Task to test read domain reset
    task test_read_domain_reset();
        // Assert read reset
        rrst_n = 0;
        #10; // Wait for a clock edge
        rrst_n = 1; // Release read reset
        #10; // Wait for a clock edge to allow DUT to process

        // Check if synchronization registers are cleared
        if (dut.mem_raddr !== 0 || dut.mem_ren !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain reset failed");
        end
    endtask

    // Task to test write pointer crossing
    task test_write_pointer_crossing();
        // Write some data
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for write clock edge
            if (wfull) begin
                wen = 0; // Stop writing if full
                break;
            end
        end
        wen = 0; // Disable write enable
        #10; // Wait for a clock edge

        // Check if write pointer crossed
        if (dut.mem_waddr !== (dut.mem_waddr & (RAM_DEPTH - 1))) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer crossing failed");
        end
    endtask

    // Task to test write pointer settled
    task test_write_pointer_settled();
        // Ensure write pointer is settled
        #10; // Wait for a clock edge
        if (dut.mem_waddr !== (dut.mem_waddr & (RAM_DEPTH - 1))) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer settled failed");
        end
    endtask

endmodule
