module tb_REQ_READ_DOMAIN_CDC;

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
        .EARLY_READ(0),
        .CLOCK_CROSSING(1),
        .ALMOST_EMPTY_THRESH(1),
        .ALMOST_FULL_THRESH(RAM_DEPTH-2)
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

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset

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
        if (dut.rd_gray_reg !== 0 || dut.wr_gray_meta !== 0 || dut.wr_gray_sync !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read domain reset failed");
        end
        rrst_n = 1; // Release read reset
        #10; // Wait for a clock edge
    endtask

    // Task to test write pointer crossing
    task test_write_pointer_crossing();
        // Write some data
        wen = 1;
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for a clock edge
            if (wfull) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] FIFO should not be full yet");
            end
        end
        wen = 0;
        #10; // Wait for a clock edge
    endtask

    // Task to test write pointer settled
    task test_write_pointer_settled();
        // Allow time for the write pointer to settle
        #20; // Increased wait time for settling
        // Check if write pointer is settled
        if (dut.mem_waddr !== (RAM_DEPTH - 1)) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer did not settle correctly");
        end
    endtask

endmodule
