module tb_REQ_FIFO_LEVELS;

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

    // DUT instance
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

        // Test scenarios
        test_fifo_levels();
        
        // End simulation
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

    // Task to test FIFO levels
    task test_fifo_levels;
        integer write_level, read_level;

        // Check write level zero
        wen = 1; // Enable write
        #10; // Wait for a clock edge
        write_level = dut.mem_waddr - dut.mem_raddr; // Calculate write level
        if (write_level !== 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected write level to be 0, got %0d", write_level);
        end

        // Write data to FIFO
        for (int i = 0; i < 3; i++) begin
            #10;
            wen = 1; // Enable write
            #10;
            wen = 0; // Disable write
        end

        // Allow time for FIFO to process writes
        #10;

        // Check write level non-zero
        write_level = dut.mem_waddr - dut.mem_raddr; // Calculate write level
        if (write_level === 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected write level to be non-zero, got %0d", write_level);
        end

        // Enable read after writing data
        ren = 1; // Enable read
        #10; // Wait for a clock edge

        // Allow time for FIFO to process read enable
        #10;

        // Check read level zero
        read_level = dut.mem_raddr - dut.mem_waddr; // Calculate read level
        if (read_level !== 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected read level to be 0, got %0d", read_level);
        end

        // Read data from FIFO
        for (int i = 0; i < 3; i++) begin
            #10;
            ren = 1; // Enable read
            #10;
            ren = 0; // Disable read
        end

        // Allow time for FIFO to process reads
        #10;

        // Check read level non-zero
        read_level = dut.mem_raddr - dut.mem_waddr; // Calculate read level
        if (read_level === 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected read level to be non-zero, got %0d", read_level);
        end
    endtask

endmodule
