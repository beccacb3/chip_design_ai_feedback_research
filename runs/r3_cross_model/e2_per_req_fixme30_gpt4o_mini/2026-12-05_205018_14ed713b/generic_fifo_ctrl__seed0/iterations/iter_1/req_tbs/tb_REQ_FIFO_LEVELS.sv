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

        // Test scenarios
        test_fifo_levels();
        
        // End simulation
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

    // Task to test FIFO levels
    task test_fifo_levels();
        integer i;
        reg [AWIDTH:0] write_ptr, read_ptr;
        reg [AWIDTH:0] sync_read_ptr, sync_write_ptr;

        // Initialize pointers
        write_ptr = 0;
        read_ptr = 0;
        sync_read_ptr = 0;
        sync_write_ptr = 0;

        // Scenario 1: Write level zero
        wen = 1;
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10;
            if (wfull) begin
                wen = 0; // Stop writing when full
                break;
            end
            write_ptr = (write_ptr + 1) % RAM_DEPTH;
            sync_read_ptr = read_ptr; // Simulate sync read pointer
            check_fifo_levels(write_ptr, sync_read_ptr, 1'b0, 1'b1);
        end

        // Scenario 2: Write level non-zero
        wen = 0; // Stop writing
        ren = 1; // Start reading
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10;
            if (rempty) begin
                ren = 0; // Stop reading when empty
                break;
            end
            read_ptr = (read_ptr + 1) % RAM_DEPTH;
            sync_write_ptr = write_ptr; // Simulate sync write pointer
            check_fifo_levels(sync_write_ptr, read_ptr, 1'b1, 1'b0);
        end

        // Scenario 3: Read level zero
        ren = 0; // Stop reading
        write_ptr = 0; // Reset write pointer
        read_ptr = 0; // Reset read pointer
        sync_read_ptr = 0; // Reset sync read pointer
        sync_write_ptr = 0; // Reset sync write pointer
        check_fifo_levels(sync_write_ptr, read_ptr, 1'b0, 1'b1);

        // Scenario 4: Read level non-zero
        wen = 1; // Start writing
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10;
            if (wfull) begin
                wen = 0; // Stop writing when full
                break;
            end
            write_ptr = (write_ptr + 1) % RAM_DEPTH;
            sync_read_ptr = read_ptr; // Simulate sync read pointer
            check_fifo_levels(write_ptr, sync_read_ptr, 1'b1, 1'b0);
        end
    endtask

    // Task to check FIFO levels
    task check_fifo_levels(input [AWIDTH:0] write_level, input [AWIDTH:0] read_level, input bit expected_empty, input bit expected_full);
        // Check write level
        if ((write_level - read_level) != 0 && expected_empty) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected empty level but got non-zero write level.");
        end
        if ((write_level - read_level) == 0 && !expected_empty) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected non-empty level but got zero write level.");
        end

        // Check read level
        if ((sync_write_ptr - read_level) != 0 && expected_full) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected full level but got non-zero read level.");
        end
        if ((sync_write_ptr - read_level) == 0 && !expected_full) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Expected non-full level but got zero read level.");
        end
    endtask

endmodule
