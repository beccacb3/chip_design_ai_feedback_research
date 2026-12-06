module tb_REQ_WRITE_DOMAIN_CDC;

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

        // Apply reset
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset

        // Test write domain reset
        test_write_domain_reset();

        // Test read pointer crossing
        test_read_pointer_crossing();

        // Test read pointer settled
        test_read_pointer_settled();

        // End simulation
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

    // Task to test write domain reset
    task test_write_domain_reset();
        // Assert reset
        wrst_n = 0;
        #10; // Wait for a clock edge
        wrst_n = 1;
        #10; // Wait for synchronization to settle

        // Check synchronization registers are cleared
        if (dut.wr_gray_reg !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared on reset");
        if (dut.rd_gray_meta !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared on reset");
        if (dut.rd_gray_sync !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared on reset");
    endtask

    // Task to test read pointer crossing
    task test_read_pointer_crossing();
        // Write some data
        wen = 1;
        #10; // Allow some time for write
        wen = 0;

        // Wait for a clock edge
        @(posedge wclk);
        
        // Check if read pointer is updated correctly
        ren = 1; // Enable read
        #10; // Allow some time for read
        ren = 0;

        // Check if read pointer has crossed
        if (dut.rd_gray_sync !== dut.wr_gray_reg) 
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Read pointer did not cross correctly");
    endtask

    // Task to test read pointer settled
    task test_read_pointer_settled();
        // Allow some time for the read pointer to settle
        #20;

        // Check if the read pointer is stable
        if (dut.rempty !== 0) 
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Read pointer not settled correctly, rempty should be 0");
    endtask

endmodule
