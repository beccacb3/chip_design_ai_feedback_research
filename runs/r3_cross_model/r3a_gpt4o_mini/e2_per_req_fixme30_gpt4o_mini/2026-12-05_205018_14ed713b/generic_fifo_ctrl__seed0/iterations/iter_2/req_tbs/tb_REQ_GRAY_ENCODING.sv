module tb_REQ_GRAY_ENCODING;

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

        // Test Gray encoding for write pointer
        test_gray_encoding_write_pointer();
        // Test Gray encoding for read pointer
        test_gray_encoding_read_pointer();

        // If all tests pass
        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    end

    // Task to test Gray encoding of write pointer
    task test_gray_encoding_write_pointer();
        reg [AWIDTH:0] expected_gray;
        integer i;

        // Test for write pointer zero
        wen = 1;
        @(posedge wclk);
        expected_gray = 0; // 0 in Gray code is 0
        check_gray_encoding(mem_waddr, expected_gray, "write_pointer_zero");

        // Test for write pointer non-zero
        for (i = 1; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            check_gray_encoding(mem_waddr, i ^ (i >> 1), "write_pointer_nonzero");
            // Enable write for the next iteration
            wen = 1; 
            @(posedge wclk); // Wait for the next clock edge to increment
        end
        wen = 0; // Disable write
    endtask

    // Task to test Gray encoding of read pointer
    task test_gray_encoding_read_pointer();
        reg [AWIDTH:0] expected_gray;
        integer i;

        // Test for read pointer zero
        ren = 1;
        @(posedge rclk);
        expected_gray = 0; // 0 in Gray code is 0
        check_gray_encoding(mem_raddr, expected_gray, "read_pointer_zero");

        // Test for read pointer non-zero
        for (i = 1; i < RAM_DEPTH; i++) begin
            @(posedge rclk);
            check_gray_encoding(mem_raddr, i ^ (i >> 1), "read_pointer_nonzero");
            // Enable read for the next iteration
            ren = 1; 
            @(posedge rclk); // Wait for the next clock edge to increment
        end
        ren = 0; // Disable read
    endtask

    // Task to check Gray encoding
    task check_gray_encoding(input [AWIDTH:0] actual, input [AWIDTH:0] expected, string reason);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Expected %0b, got %0b for %s", expected, actual, reason);
        end
    endtask

endmodule
