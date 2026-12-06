// Testbench for generic_fifo_ctrl
// Covers all specified behaviors and corner cases
// Uses Icarus Verilog compatible constructs

module tb_generic_fifo_ctrl;

    // DUT parameters
    parameter AWIDTH = 3;
    parameter RAM_DEPTH = (1 << AWIDTH);
    parameter EARLY_READ = 0;
    parameter CLOCK_CROSSING = 1;
    parameter ALMOST_EMPTY_THRESH = 1;
    parameter ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // Testbench-local constants
    localparam TIMEOUT = 10000;
    localparam CLK_PERIOD_W = 10;
    localparam CLK_PERIOD_R = 12; // Different period for CDC testing

    // DUT signals
    logic wclk;
    logic wrst_n;
    logic wen;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk;
    logic rrst_n;
    logic ren;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

    // Testbench state
    integer test_num;
    integer i, j;
    integer timeout_counter;
    logic [AWIDTH:0] expected_wr_ptr;
    logic [AWIDTH:0] expected_rd_ptr;
    integer fifo_count; // Track number of elements in FIFO
    logic [AWIDTH:0] expected_mem_waddr;
    logic [AWIDTH:0] expected_mem_raddr;
    logic expected_wfull;
    logic expected_walmost_full;
    logic expected_rempty;
    logic expected_ralmost_empty;
    logic expected_mem_wen;
    logic expected_mem_ren;

    // Instantiate DUT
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

    // Clock generation
    initial begin
        wclk = 0;
        forever #(CLK_PERIOD_W/2) wclk = ~wclk;
    end

    initial begin
        rclk = 0;
        forever #(CLK_PERIOD_R/2) rclk = ~rclk;
    end

    // Update expected state after write operations
    task update_after_write();
        if (wen && !wfull) begin
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            fifo_count = fifo_count + 1;
        end
    endtask

    // Update expected state after read operations
    task update_after_read();
        if (ren && !rempty) begin
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            fifo_count = fifo_count - 1;
        end
    endtask

    // Calculate expected outputs based on current state
    task calculate_expected_outputs();
        // Expected addresses
        expected_mem_waddr = expected_wr_ptr;
        expected_mem_raddr = expected_rd_ptr;

        // Expected full/empty
        if (fifo_count == RAM_DEPTH)
            expected_wfull = 1'b1;
        else
            expected_wfull = 1'b0;

        if (fifo_count == 0)
            expected_rempty = 1'b1;
        else
            expected_rempty = 1'b0;

        // Expected almost full/empty
        if (fifo_count >= ALMOST_FULL_THRESH)
            expected_walmost_full = 1'b1;
        else
            expected_walmost_full = 1'b0;

        if (fifo_count <= ALMOST_EMPTY_THRESH)
            expected_ralmost_empty = 1'b1;
        else
            expected_ralmost_empty = 1'b0;

        // Expected memory enables
        expected_mem_wen = wen && !wfull;
        expected_mem_ren = ren && !rempty;
    endtask

    // Check outputs against expected values
    task check_outputs(string check_name);
        logic mismatch;
        mismatch = 1'b0;

        if (wfull !== expected_wfull) begin
            $display("FAIL: %s - wfull mismatch: got %b, expected %b", check_name, wfull, expected_wfull);
            mismatch = 1'b1;
        end
        if (walmost_full !== expected_walmost_full) begin
            $display("FAIL: %s - walmost_full mismatch: got %b, expected %b", check_name, walmost_full, expected_walmost_full);
            mismatch = 1'b1;
        end
        if (rempty !== expected_rempty) begin
            $display("FAIL: %s - rempty mismatch: got %b, expected %b", check_name, rempty, expected_rempty);
            mismatch = 1'b1;
        end
        if (ralmost_empty !== expected_ralmost_empty) begin
            $display("FAIL: %s - ralmost_empty mismatch: got %b, expected %b", check_name, ralmost_empty, expected_ralmost_empty);
            mismatch = 1'b1;
        end
        if (mem_wen !== expected_mem_wen) begin
            $display("FAIL: %s - mem_wen mismatch: got %b, expected %b", check_name, mem_wen, expected_mem_wen);
            mismatch = 1'b1;
        end
        if (mem_ren !== expected_mem_ren) begin
            $display("FAIL: %s - mem_ren mismatch: got %b, expected %b", check_name, mem_ren, expected_mem_ren);
            mismatch = 1'b1;
        end
        if (mem_waddr !== expected_mem_waddr) begin
            $display("FAIL: %s - mem_waddr mismatch: got %d, expected %d", check_name, mem_waddr, expected_mem_waddr);
            mismatch = 1'b1;
        end
        if (mem_raddr !== expected_mem_raddr) begin
            $display("FAIL: %s - mem_raddr mismatch: got %d, expected %d", check_name, mem_raddr, expected_mem_raddr);
            mismatch = 1'b1;
        end

        if (mismatch)
            $fatal(1, "FAIL: %s - Output mismatch detected", check_name);
    endtask

    // Wait for specified number of write clock cycles
    task wait_wclk(int cycles);
        repeat(cycles) @(posedge wclk);
    endtask

    // Wait for specified number of read clock cycles
    task wait_rclk(int cycles);
        repeat(cycles) @(posedge rclk);
    endtask

    // Apply write reset
    task apply_wreset();
        @(negedge wclk);
        wrst_n = 1'b0;
        wen = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        expected_wr_ptr = '0;
        fifo_count = 0;
        // Wait for reset to propagate
        wait_wclk(2);
    endtask

    // Apply read reset
    task apply_rreset();
        @(negedge rclk);
        rrst_n = 1'b0;
        ren = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        expected_rd_ptr = '0;
        fifo_count = 0;
        // Wait for reset to propagate
        wait_rclk(2);
    endtask

    // Apply both resets
    task apply_reset();
        fork
            apply_wreset();
            apply_rreset();
        join
        // After both resets, synchronize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        fifo_count = 0;
        // Wait for CDC synchronization
        wait_wclk(5);
        wait_rclk(5);
    endtask

    // Perform a write operation
    task do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        update_after_write();
        // Wait for write to complete
        wait_wclk(1);
    endtask

    // Perform a read operation
    task do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        update_after_read();
        // Wait for read to complete
        wait_rclk(1);
    endtask

    // Wait for CDC synchronization to settle
    task wait_cdc_sync();
        // Allow time for double-flop synchronization
        wait_wclk(5);
        wait_rclk(5);
    endtask

    // Test: Reset behavior
    task test_reset();
        test_num = 1;
        $display("Test %0d: Reset behavior", test_num);

        // Apply reset
        apply_reset();

        // Check outputs after reset
        calculate_expected_outputs();
        check_outputs("After reset");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Single write
    task test_single_write();
        test_num = 2;
        $display("Test %0d: Single write", test_num);

        apply_reset();

        // Perform single write
        do_write();
        wait_cdc_sync();

        // Check outputs
        calculate_expected_outputs();
        check_outputs("After single write");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Single read from empty (should be ignored)
    task test_read_empty();
        test_num = 3;
        $display("Test %0d: Read from empty", test_num);

        apply_reset();

        // Attempt read from empty
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        wait_rclk(1);

        // Check that read was ignored
        calculate_expected_outputs();
        check_outputs("Read from empty");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Write to full (should be ignored)
    task test_write_full();
        test_num = 4;
        $display("Test %0d: Write to full", test_num);

        apply_reset();

        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Check full condition
        calculate_expected_outputs();
        check_outputs("FIFO full");

        // Attempt write to full
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        wait_wclk(1);

        // Check that write was ignored
        calculate_expected_outputs();
        check_outputs("Write to full ignored");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Fill and empty FIFO
    task test_fill_empty();
        test_num = 5;
        $display("Test %0d: Fill and empty FIFO", test_num);

        apply_reset();

        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Check full
        calculate_expected_outputs();
        check_outputs("FIFO full after fill");

        // Empty FIFO
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_read();
        end
        wait_cdc_sync();

        // Check empty
        calculate_expected_outputs();
        check_outputs("FIFO empty after drain");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Almost full threshold
    task test_almost_full();
        test_num = 6;
        $display("Test %0d: Almost full threshold", test_num);

        apply_reset();

        // Write until almost full threshold - 1
        for (i = 0; i < ALMOST_FULL_THRESH - 1; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Check not almost full yet
        calculate_expected_outputs();
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - walmost_full should be 0 before threshold", test_num);
        end

        // Write one more to reach threshold
        do_write();
        wait_cdc_sync();

        // Check almost full
        calculate_expected_outputs();
        if (walmost_full !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - walmost_full should be 1 at threshold", test_num);
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Almost empty threshold
    task test_almost_empty();
        test_num = 7;
        $display("Test %0d: Almost empty threshold", test_num);

        apply_reset();

        // Write enough to be above almost empty
        for (i = 0; i < ALMOST_EMPTY_THRESH + 2; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Check not almost empty
        calculate_expected_outputs();
        if (ralmost_empty !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - ralmost_empty should be 0 above threshold", test_num);
        end

        // Read until at threshold
        for (i = 0; i < 2; i = i + 1) begin
            do_read();
        end
        wait_cdc_sync();

        // Check almost empty
        calculate_expected_outputs();
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - ralmost_empty should be 1 at threshold", test_num);
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Pointer wrap-around
    task test_pointer_wrap();
        test_num = 8;
        $display("Test %0d: Pointer wrap-around", test_num);

        apply_reset();

        // Write and read multiple times to cause wrap-around
        for (j = 0; j < 3; j = j + 1) begin
            // Write half FIFO
            for (i = 0; i < RAM_DEPTH/2; i = i + 1) begin
                do_write();
            end
            wait_cdc_sync();

            // Read half FIFO
            for (i = 0; i < RAM_DEPTH/2; i = i + 1) begin
                do_read();
            end
            wait_cdc_sync();
        end

        // Check outputs
        calculate_expected_outputs();
        check_outputs("After pointer wrap-around");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Concurrent read and write
    task test_concurrent_rw();
        test_num = 9;
        $display("Test %0d: Concurrent read and write", test_num);

        apply_reset();

        // Pre-fill with some data
        for (i = 0; i < 3; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Perform concurrent read and write
        fork
            begin
                @(negedge wclk);
                wen = 1'b1;
                @(negedge wclk);
                wen = 1'b0;
            end
            begin
                @(negedge rclk);
                ren = 1'b1;
                @(negedge rclk);
                ren = 1'b0;
            end
        join

        // Update expected state
        if (!wfull) begin
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            fifo_count = fifo_count + 1;
        end
        if (!rempty) begin
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            fifo_count = fifo_count - 1;
        end

        wait_cdc_sync();

        // Check outputs
        calculate_expected_outputs();
        check_outputs("After concurrent read/write");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Write enable and read enable held high for multiple cycles
    task test_continuous_enable();
        test_num = 10;
        $display("Test %0d: Continuous enable signals", test_num);

        apply_reset();

        // Hold write enable high for multiple cycles
        @(negedge wclk);
        wen = 1'b1;
        wait_wclk(3);
        wen = 1'b0;

        // Update expected state (3 writes, but may be limited by full)
        for (i = 0; i < 3; i = i + 1) begin
            if (fifo_count < RAM_DEPTH) begin
                expected_wr_ptr = expected_wr_ptr + 1'b1;
                fifo_count = fifo_count + 1;
            end
        end
        wait_cdc_sync();

        calculate_expected_outputs();
        check_outputs("After continuous write enable");

        // Hold read enable high for multiple cycles
        @(negedge rclk);
        ren = 1'b1;
        wait_rclk(3);
        ren = 1'b0;

        // Update expected state
        for (i = 0; i < 3; i = i + 1) begin
            if (fifo_count > 0) begin
                expected_rd_ptr = expected_rd_ptr + 1'b1;
                fifo_count = fifo_count - 1;
            end
        end
        wait_cdc_sync();

        calculate_expected_outputs();
        check_outputs("After continuous read enable");

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Reset during operation
    task test_reset_during_op();
        test_num = 11;
        $display("Test %0d: Reset during operation", test_num);

        apply_reset();

        // Write some data
        for (i = 0; i < 3; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // Apply write reset only
        apply_wreset();
        wait_cdc_sync();

        // Check that write pointer is reset
        if (mem_waddr !== '0) begin
            $fatal(1, "FAIL: Test %0d - Write address not reset", test_num);
        end

        // Apply read reset only
        apply_rreset();
        wait_cdc_sync();

        // Check that read pointer is reset
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: Test %0d - Read address not reset", test_num);
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Memory write enable behavior
    task test_mem_wen();
        test_num = 12;
        $display("Test %0d: Memory write enable", test_num);

        apply_reset();

        // mem_wen should be 0 when wen is 0
        @(negedge wclk);
        wen = 1'b0;
        wait_wclk(1);
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - mem_wen should be 0 when wen=0", test_num);
        end

        // mem_wen should be 1 when wen=1 and not full
        @(negedge wclk);
        wen = 1'b1;
        wait_wclk(1);
        if (mem_wen !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - mem_wen should be 1 when wen=1 and not full", test_num);
        end
        wen = 1'b0;

        // Fill FIFO
        for (i = 0; i < RAM_DEPTH - 1; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();

        // mem_wen should be 0 when full
        @(negedge wclk);
        wen = 1'b1;
        wait_wclk(1);
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - mem_wen should be 0 when full", test_num);
        end
        wen = 1'b0;

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Memory read enable behavior
    task test_mem_ren();
        test_num = 13;
        $display("Test %0d: Memory read enable", test_num);

        apply_reset();

        // mem_ren should be 0 when ren is 0
        @(negedge rclk);
        ren = 1'b0;
        wait_rclk(1);
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - mem_ren should be 0 when ren=0", test_num);
        end

        // mem_ren should be 0 when empty even if ren=1
        @(negedge rclk);
        ren = 1'b1;
        wait_rclk(1);
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - mem_ren should be 0 when empty", test_num);
        end
        ren = 1'b0;

        // Write one element
        do_write();
        wait_cdc_sync();

        // mem_ren should be 1 when ren=1 and not empty
        @(negedge rclk);
        ren = 1'b1;
        wait_rclk(1);
        if (mem_ren !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - mem_ren should be 1 when ren=1 and not empty", test_num);
        end
        ren = 1'b0;

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Address increment behavior
    task test_address_increment();
        test_num = 14;
        $display("Test %0d: Address increment", test_num);

        apply_reset();

        // Check initial addresses
        if (mem_waddr !== '0) begin
            $fatal(1, "FAIL: Test %0d - Initial write address not 0", test_num);
        end
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: Test %0d - Initial read address not 0", test_num);
        end

        // Write and check address increments
        for (i = 0; i < 4; i = i + 1) begin
            do_write();
            wait_wclk(1);
            if (mem_waddr !== (i + 1) % (RAM_DEPTH + 1)) begin
                $fatal(1, "FAIL: Test %0d - Write address not incrementing correctly", test_num);
            end
        end

        // Read and check address increments
        for (i = 0; i < 4; i = i + 1) begin
            do_read();
            wait_rclk(1);
            if (mem_raddr !== (i + 1) % (RAM_DEPTH + 1)) begin
                $fatal(1, "FAIL: Test %0d - Read address not incrementing correctly", test_num);
            end
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: CDC synchronization with different clock frequencies
    task test_cdc_sync();
        test_num = 15;
        $display("Test %0d: CDC synchronization", test_num);

        apply_reset();

        // Perform rapid writes
        for (i = 0; i < 5; i = i + 1) begin
            do_write();
        end

        // Wait for synchronization to read domain
        wait_rclk(10);

        // Check that read side sees the writes
        calculate_expected_outputs();
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - Read side should see data after CDC sync", test_num);
        end

        // Perform rapid reads
        for (i = 0; i < 5; i = i + 1) begin
            do_read();
        end

        // Wait for synchronization to write domain
        wait_wclk(10);

        // Check that write side sees the reads
        calculate_expected_outputs();
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - Write side should see free space after CDC sync", test_num);
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Full and empty edge cases
    task test_full_empty_edges();
        test_num = 16;
        $display("Test %0d: Full and empty edge cases", test_num);

        apply_reset();

        // Test empty condition
        calculate_expected_outputs();
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - Should be empty after reset", test_num);
        end

        // Write one, should not be empty
        do_write();
        wait_cdc_sync();
        calculate_expected_outputs();
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - Should not be empty after write", test_num);
        end

        // Read one, should be empty again
        do_read();
        wait_cdc_sync();
        calculate_expected_outputs();
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - Should be empty after read", test_num);
        end

        // Fill to full
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            do_write();
        end
        wait_cdc_sync();
        calculate_expected_outputs();
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - Should be full", test_num);
        end

        // Read one, should not be full
        do_read();
        wait_cdc_sync();
        calculate_expected_outputs();
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - Should not be full after read", test_num);
        end

        $display("Test %0d PASSED", test_num);
    endtask

    // Test: Stress test with random operations
    task test_stress();
        test_num = 17;
        $display("Test %0d: Stress test", test_num);

        apply_reset();

        // Perform many operations
        for (j = 0; j < 50; j = j + 1) begin
            // Randomly write or read
            if (j % 3 == 0) begin
                // Write if not full
                if (!wfull) begin
                    do_write();
                end
            end else if (j % 3 == 1) begin
                // Read if not empty
                if (!rempty) begin
                    do_read();
                end
            end else begin
                // Both write and read
                if (!wfull) begin
                    do_write();
                end
                if (!rempty) begin
                    do_read();
                end
            end
            wait_cdc_sync();
        end

        // Final check
        calculate_expected_outputs();
        check_outputs("After stress test");

        $display("Test %0d PASSED", test_num);
    endtask

    // Main test sequence
    initial begin
        $display("Starting generic_fifo_ctrl testbench");
        $display("Parameters: AWIDTH=%0d, RAM_DEPTH=%0d, EARLY_READ=%0d, CLOCK_CROSSING=%0d",
                 AWIDTH, RAM_DEPTH, EARLY_READ, CLOCK_CROSSING);
        $display("ALMOST_EMPTY_THRESH=%0d, ALMOST_FULL_THRESH=%0d",
                 ALMOST_EMPTY_THRESH, ALMOST_FULL_THRESH);

        // Initialize signals
        wclk = 0;
        rclk = 0;
        wrst_n = 1;
        rrst_n = 1;
        wen = 0;
        ren = 0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        fifo_count = 0;

        // Run all tests
        test_reset();
        test_single_write();
        test_read_empty();
        test_write_full();
        test_fill_empty();
        test_almost_full();
        test_almost_empty();
        test_pointer_wrap();
        test_concurrent_rw();
        test_continuous_enable();
        test_reset_during_op();
        test_mem_wen();
        test_mem_ren();
        test_address_increment();
        test_cdc_sync();
        test_full_empty_edges();
        test_stress();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        timeout_counter = 0;
        #TIMEOUT;
        $fatal(1, "FAIL: Timeout - tests did not complete within %0d time units", TIMEOUT);
    end

endmodule
