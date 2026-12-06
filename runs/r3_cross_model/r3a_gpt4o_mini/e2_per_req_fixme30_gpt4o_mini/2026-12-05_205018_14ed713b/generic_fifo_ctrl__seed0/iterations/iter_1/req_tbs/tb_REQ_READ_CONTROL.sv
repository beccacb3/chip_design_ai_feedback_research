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

    // DUT instantiation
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
        #10;
        rrst_n = 1; // Release read reset

        // Test read reset
        test_read_reset();

        // Test accepted read
        test_accepted_read();

        // Test empty read request
        test_empty_read_request();

        // Test read disabled
        test_read_disabled();

        // Test read pointer wrap
        test_read_pointer_wrap();

        // End of tests
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

    // Task to test read reset
    task test_read_reset();
        // Assert read reset
        rrst_n = 0;
        #10;
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not cleared to zero on reset.");
        end
        rrst_n = 1;
        #10; // Allow time for the reset to settle
    endtask

    // Task to test accepted read
    task test_accepted_read();
        // Setup FIFO with one item
        wen = 1;
        #10;
        wen = 0;
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read address not correct after accepted read.");
        end
        ren = 0; // Disable read
        #10;
    endtask

    // Task to test empty read request
    task test_empty_read_request();
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        if (rempty !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO should be empty.");
        end
        ren = 0; // Disable read
        #10;
    endtask

    // Task to test read disabled
    task test_read_disabled();
        ren = 0; // Disable read
        #10; // Allow time for the read operation
        if (mem_ren !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Memory read enable should be low when read is disabled.");
        end
    endtask

    // Task to test read pointer wrap
    task test_read_pointer_wrap();
        // Fill FIFO to wrap around
        for (int i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Allow time for the write operation
        end
        wen = 0;
        ren = 1; // Enable read
        #10; // Allow time for the read operation
        for (int i = 0; i < RAM_DEPTH; i++) begin
            if (mem_raddr !== i) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] Read address mismatch during wrap.");
            end
            #10; // Allow time for the read operation
        end
        ren = 0; // Disable read
        #10;
    endtask

endmodule
