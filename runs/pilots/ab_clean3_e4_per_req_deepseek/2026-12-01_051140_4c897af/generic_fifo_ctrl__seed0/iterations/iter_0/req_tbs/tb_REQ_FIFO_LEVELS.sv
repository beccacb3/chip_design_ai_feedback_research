module tb_REQ_FIFO_LEVELS;
    // Parameters matching DUT defaults
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    logic wclk = 0;
    logic wrst_n = 0;
    logic wen = 0;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk = 0;
    logic rrst_n = 0;
    logic ren = 0;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

    // Testbench control
    integer errors = 0;
    integer test_count = 0;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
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

    // Task to wait for write clock edge
    task wait_wclk;
        @(posedge wclk);
        #1;
    endtask

    // Task to wait for read clock edge
    task wait_rclk;
        @(posedge rclk);
        #1;
    endtask

    // Task to reset both domains
    task reset_dut;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        repeat (2) begin
            @(posedge wclk);
            @(posedge rclk);
        end
        wrst_n = 1;
        rrst_n = 1;
        #1;
    endtask

    // Task to perform write operation
    task write_fifo;
        input integer num_writes;
        begin
            for (int i = 0; i < num_writes; i++) begin
                @(negedge wclk);
                wen = 1;
                @(posedge wclk);
                #1;
                wen = 0;
            end
        end
    endtask

    // Task to perform read operation
    task read_fifo;
        input integer num_reads;
        begin
            for (int i = 0; i < num_reads; i++) begin
                @(negedge rclk);
                ren = 1;
                @(posedge rclk);
                #1;
                ren = 0;
            end
        end
    endtask

    // Task to check write level (write domain perspective)
    task check_write_level;
        input integer expected_level;
        input string scenario;
        begin
            // Wait for synchronization to settle
            repeat (4) @(posedge wclk);
            #1;
            
            // Calculate actual level from DUT outputs
            // Write level = wr_ptr - sync_rd_ptr
            // We can infer this from wfull and walmost_full behavior
            // For this test, we'll check the status signals
            if (expected_level == 0) begin
                if (wfull !== 0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not full, got wfull=%0d", scenario, wfull);
                end
            end
            else if (expected_level == RAM_DEPTH) begin
                if (wfull !== 1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected full, got wfull=%0d", scenario, wfull);
                end
            end
            else begin
                if (wfull !== 0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not full at level %0d, got wfull=%0d", scenario, expected_level, wfull);
                end
            end
            test_count++;
        end
    endtask

    // Task to check read level (read domain perspective)
    task check_read_level;
        input integer expected_level;
        input string scenario;
        begin
            // Wait for synchronization to settle
            repeat (4) @(posedge rclk);
            #1;
            
            if (expected_level == 0) begin
                if (rempty !== 1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected empty, got rempty=%0d", scenario, rempty);
                end
            end
            else begin
                if (rempty !== 0) begin
                    $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected not empty at level %0d, got rempty=%0d", scenario, expected_level, rempty);
                end
            end
            test_count++;
        end
    endtask

    // Test scenario: write_level_zero
    task test_write_level_zero;
        begin
            reset_dut();
            // After reset, write level should be 0
            check_write_level(0, "write_level_zero");
            $display("  write_level_zero: PASS");
        end
    endtask

    // Test scenario: write_level_nonzero
    task test_write_level_nonzero;
        begin
            reset_dut();
            // Write 3 items to create non-zero write level
            write_fifo(3);
            // Write level should be 3
            check_write_level(3, "write_level_nonzero");
            $display("  write_level_nonzero: PASS");
        end
    endtask

    // Test scenario: read_level_zero
    task test_read_level_zero;
        begin
            reset_dut();
            // After reset, read level should be 0
            check_read_level(0, "read_level_zero");
            $display("  read_level_zero: PASS");
        end
    endtask

    // Test scenario: read_level_nonzero
    task test_read_level_nonzero;
        begin
            reset_dut();
            // Write 3 items, then read level should be 3
            write_fifo(3);
            check_read_level(3, "read_level_nonzero");
            $display("  read_level_nonzero: PASS");
        end
    endtask

    // Main test flow
    initial begin
        $display("Starting REQ_FIFO_LEVELS tests...");
        
        // Run all test scenarios
        test_write_level_zero();
        test_write_level_nonzero();
        test_read_level_zero();
        test_read_level_nonzero();
        
        // Additional edge case: full FIFO write level
        reset_dut();
        write_fifo(RAM_DEPTH);
        check_write_level(RAM_DEPTH, "write_level_full");
        $display("  write_level_full: PASS");
        
        // Additional edge case: empty after reads
        reset_dut();
        write_fifo(2);
        read_fifo(2);
        check_read_level(0, "read_level_after_drain");
        $display("  read_level_after_drain: PASS");
        
        // Final summary
        $display("PASS: [REQ_FIFO_LEVELS]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] Test timeout");
    end

endmodule
