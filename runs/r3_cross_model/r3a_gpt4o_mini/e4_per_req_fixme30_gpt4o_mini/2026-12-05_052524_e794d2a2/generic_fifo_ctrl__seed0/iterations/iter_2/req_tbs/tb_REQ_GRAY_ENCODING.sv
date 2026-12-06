module tb_REQ_GRAY_ENCODING;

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

    // Clock Generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Reset and Initialization
    initial begin
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset
        #10;
        test_gray_encoding();
    end

    // Test Gray Encoding
    task test_gray_encoding();
        // Test cases for write pointer
        check_gray_encoding(0); // write_pointer_zero
        check_gray_encoding(1); // write_pointer_nonzero
        check_gray_encoding(2); // write_pointer_nonzero
        check_gray_encoding(3); // write_pointer_nonzero
        check_gray_encoding(4); // write_pointer_nonzero
        check_gray_encoding(5); // write_pointer_nonzero
        check_gray_encoding(6); // write_pointer_nonzero
        check_gray_encoding(7); // write_pointer_nonzero

        // Test cases for read pointer
        check_gray_encoding(0); // read_pointer_zero
        check_gray_encoding(1); // read_pointer_nonzero
        check_gray_encoding(2); // read_pointer_nonzero
        check_gray_encoding(3); // read_pointer_nonzero
        check_gray_encoding(4); // read_pointer_nonzero
        check_gray_encoding(5); // read_pointer_nonzero
        check_gray_encoding(6); // read_pointer_nonzero
        check_gray_encoding(7); // read_pointer_nonzero

        $display("PASS: [REQ_GRAY_ENCODING]");
        $finish;
    endtask

    // Check Gray Encoding
    task check_gray_encoding(input int pointer);
        reg [AWIDTH:0] expected_gray_code;

        // Write Pointer Check
        @(posedge wclk);
        wen = 1;
        // Simulate writing to FIFO
        #1; // Wait for the DUT to process
        wen = 0;

        // Calculate expected Gray code
        expected_gray_code = pointer ^ (pointer >> 1);
        #1; // Wait for the DUT to settle
        if (mem_waddr !== expected_gray_code) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Write Pointer Gray Code mismatch: expected %0d, got %0d", expected_gray_code, mem_waddr);
        end

        // Read Pointer Check
        @(posedge rclk);
        ren = 1;
        // Simulate reading from FIFO
        #1; // Wait for the DUT to process
        ren = 0;

        // Calculate expected Gray code for read pointer
        expected_gray_code = pointer ^ (pointer >> 1);
        #1; // Wait for the DUT to settle
        if (mem_raddr !== expected_gray_code) begin
            $fatal(1, "FAIL: [REQ_GRAY_ENCODING] Read Pointer Gray Code mismatch: expected %0d, got %0d", expected_gray_code, mem_raddr);
        end
    endtask

endmodule
