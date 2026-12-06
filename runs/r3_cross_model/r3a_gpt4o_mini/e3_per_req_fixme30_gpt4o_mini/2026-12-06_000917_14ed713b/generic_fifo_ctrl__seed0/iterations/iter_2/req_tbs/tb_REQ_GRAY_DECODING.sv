module tb_REQ_GRAY_DECODING;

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

    // Instantiate the DUT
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

    // Reset and stimulus generation
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Apply reset
        #10;
        wrst_n = 1;
        rrst_n = 1;

        // Test Gray code conversion for write
        test_write_gray_zero();
        test_write_gray_nonzero();
        
        // Test Gray code conversion for read
        test_read_gray_zero();
        test_read_gray_nonzero();

        // End simulation
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end

    // Task to test write gray code zero
    task test_write_gray_zero();
        // Wait for the FIFO to be empty
        @(posedge wclk);
        if (!rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should be empty before writing.");
        end
        
        // Write operation
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 0 for first write.");
        end
    endtask

    // Task to test write gray code non-zero
    task test_write_gray_nonzero();
        // Wait for the FIFO to be empty
        @(posedge wclk);
        if (!rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should be empty before writing.");
        end
        
        // Write operation
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        
        if (mem_waddr !== 1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 1 for second write.");
        end
    endtask

    // Task to test read gray code zero
    task test_read_gray_zero();
        // Fill FIFO with one write
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle

        // Wait for FIFO to not be empty
        @(posedge rclk);
        if (rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should not be empty before reading.");
        end

        // Read operation
        ren = 1;
        @(posedge rclk);
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be 0 for first read.");
        end
        ren = 0;
    endtask

    // Task to test read gray code non-zero
    task test_read_gray_nonzero();
        // Fill FIFO with two writes
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle
        wen = 1;
        @(posedge wclk);
        wen = 0;
        @(posedge wclk); // Wait for the next clock edge to settle

        // Wait for FIFO to not be empty
        @(posedge rclk);
        if (rempty) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] FIFO should not be empty before reading.");
        end

        // Read operation
        ren = 1;
        @(posedge rclk);
        @(posedge rclk); // Wait for the next clock edge to settle
        if (mem_raddr !== 1) begin
            $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be 1 for second read.");
        end
        ren = 0;
    endtask

endmodule
