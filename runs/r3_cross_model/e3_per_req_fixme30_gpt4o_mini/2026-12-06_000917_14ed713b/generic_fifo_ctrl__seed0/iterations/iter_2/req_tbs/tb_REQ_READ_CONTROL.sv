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

        // If all tests pass
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

    // Task to test read reset
    task test_read_reset();
        // Assert read reset
        rrst_n = 0;
        #10; // Wait for a clock edge
        rrst_n = 1;
        #10; // Wait for a clock edge

        // Check if read pointer is reset (should be 0)
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not reset to zero on read reset.");
        end
    endtask

    // Task to test accepted read
    task test_accepted_read();
        // Write some data first (simulate write enable)
        wen = 1;
        #10; // Allow some time for write
        wen = 0;

        // Now perform a read
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer is incremented
        if (mem_raddr !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not incremented on accepted read.");
        end
    endtask

    // Task to test empty read request
    task test_empty_read_request();
        // Ensure FIFO is empty
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer does not increment
        if (mem_raddr !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced on empty read request.");
        end
    endtask

    // Task to test read disabled
    task test_read_disabled();
        // Disable read
        ren = 0;
        #10; // Allow some time

        // Attempt to read
        ren = 1;
        #10; // Allow read to take effect
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer does not increment
        if (mem_raddr !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced when read is disabled.");
        end
    endtask

    // Task to test read pointer wrap
    task test_read_pointer_wrap();
        // Fill FIFO to wrap around
        wen = 1;
        #10; // Allow write
        wen = 0;

        // Read until wrap
        ren = 1;
        #10; // Allow read
        ren = 0;

        // Read again to wrap
        ren = 1;
        #10; // Allow read
        ren = 0;

        // Wait for the next clock edge
        #10; 
        // Check if read pointer wraps correctly
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not wrap correctly.");
        end
    endtask

endmodule
