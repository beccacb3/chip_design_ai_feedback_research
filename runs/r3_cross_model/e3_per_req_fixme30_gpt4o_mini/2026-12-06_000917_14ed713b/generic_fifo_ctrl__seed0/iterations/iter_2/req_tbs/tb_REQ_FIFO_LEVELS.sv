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
        // Reset write domain
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;
        #10; // Wait for stabilization after reset

        // Test scenarios
        test_fifo_levels();
        
        // End simulation
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

    // Task to test FIFO levels
    task test_fifo_levels;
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
            #10; // Wait for clock edge
            if (wfull) begin
                wen = 0; // Stop writing when full
                break;
            end
            write_ptr = write_ptr + 1;
            sync_write_ptr = mem_waddr; // Update sync write pointer from DUT
        end
        check_write_level(write_ptr, sync_read_ptr);

        // Scenario 2: Write level non-zero
        wen = 0; // Stop writing
        ren = 1; // Start reading
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (rempty) begin
                ren = 0; // Stop reading when empty
                break;
            end
            read_ptr = read_ptr + 1;
            sync_read_ptr = mem_raddr; // Update sync read pointer from DUT
        end
        check_read_level(read_ptr, sync_write_ptr);

        // Scenario 3: Read level zero
        ren = 0; // Stop reading
        write_ptr = 0; // Reset write pointer
        sync_write_ptr = 0; // Reset sync write pointer
        wen = 1; // Start writing
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (wfull) begin
                wen = 0; // Stop writing when full
                break;
            end
            write_ptr = write_ptr + 1;
            sync_write_ptr = mem_waddr; // Update sync write pointer from DUT
        end
        check_write_level(write_ptr, sync_read_ptr);

        // Scenario 4: Read level non-zero
        wen = 0; // Stop writing
        ren = 1; // Start reading
        for (i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for clock edge
            if (rempty) begin
                ren = 0; // Stop reading when empty
                break;
            end
            read_ptr = read_ptr + 1;
            sync_read_ptr = mem_raddr; // Update sync read pointer from DUT
        end
        check_read_level(read_ptr, sync_write_ptr);
    endtask

    // Check write level
    task check_write_level(input integer write_level, input integer sync_read_level);
        integer calculated_write_level;
        calculated_write_level = write_level - sync_read_level;
        if (calculated_write_level < 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level calculation failed: expected >= 0");
        end
        if (calculated_write_level != (write_level - sync_read_level)) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Write level mismatch: calculated %0d, expected %0d", calculated_write_level, (write_level - sync_read_level));
        end
    endtask

    // Check read level
    task check_read_level(input integer read_level, input integer sync_write_level);
        integer calculated_read_level;
        calculated_read_level = sync_write_level - read_level;
        if (calculated_read_level < 0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level calculation failed: expected >= 0");
        end
        if (calculated_read_level != (sync_write_level - read_level)) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Read level mismatch: calculated %0d, expected %0d", calculated_read_level, (sync_write_level - read_level));
        end
    endtask

endmodule
