module tb_REQ_GRAY_DECODING;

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
        .EARLY_READ(0),
        .CLOCK_CROSSING(1)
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
        // Reset DUT
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;
        #10;

        // Test write Gray code conversion
        test_write_gray_code_conversion();

        // Test read Gray code conversion
        test_read_gray_code_conversion();

        // End simulation
        $display("PASS: [REQ_GRAY_DECODING]");
        $finish;
    end

    // Task to test write Gray code conversion
    task test_write_gray_code_conversion();
        integer i;
        reg [AWIDTH:0] expected_waddr;
        
        // Write data to FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            wen = 1;
            #10; // Wait for the write operation to settle
            expected_waddr = i ^ (i >> 1); // Gray code conversion
            #5; // Additional delay to ensure mem_waddr is stable
            if (mem_waddr !== expected_waddr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Write Gray code conversion failed. Expected: %b, Got: %b", expected_waddr, mem_waddr);
            end
            #10; // Allow some time before next write
        end
        wen = 0; // Disable write
    endtask

    // Task to test read Gray code conversion
    task test_read_gray_code_conversion();
        integer i;
        reg [AWIDTH:0] expected_raddr;
        
        // Read data from FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            ren = 1;
            #10; // Wait for the read operation to settle
            expected_raddr = i ^ (i >> 1); // Gray code conversion
            #5; // Additional delay to ensure mem_raddr is stable
            if (mem_raddr !== expected_raddr) begin
                $fatal(1, "FAIL: [REQ_GRAY_DECODING] Read Gray code conversion failed. Expected: %b, Got: %b", expected_raddr, mem_raddr);
            end
            #10; // Allow some time before next read
        end
        ren = 0; // Disable read
    endtask

endmodule
