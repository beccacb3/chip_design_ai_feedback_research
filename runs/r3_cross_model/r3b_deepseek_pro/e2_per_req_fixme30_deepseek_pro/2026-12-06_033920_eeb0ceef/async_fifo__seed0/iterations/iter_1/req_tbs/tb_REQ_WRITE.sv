// Testbench for REQ_WRITE: Verify write operations in async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

`timescale 1ns / 1ps

module tb_REQ_WRITE;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Expected state tracking
    reg [W-1:0]     expected_mem [0:DP-1];
    reg [AW-1:0]    expected_wr_ptr;
    reg [AW-1:0]    expected_rd_ptr;
    reg             expected_full;
    reg             expected_empty;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk     (wr_clk),
        .wr_reset_n (wr_reset_n),
        .wr_en      (wr_en),
        .wr_data    (wr_data),
        .full       (full),
        .afull      (afull),
        .rd_clk     (rd_clk),
        .rd_reset_n (rd_reset_n),
        .rd_en      (rd_en),
        .empty      (empty),
        .aempty     (aempty),
        .rd_data    (rd_data)
    );

    // Clock generation
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Task: Initialize expected state
    task init_expected_state();
        integer i;
        begin
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_full = 0;
            expected_empty = 1;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
        end
    endtask

    // Task: Apply write reset
    task apply_wr_reset();
        begin
            wr_reset_n = 0;
            wr_en = 0;
            wr_data = 0;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_reset_n = 1;
            @(posedge wr_clk);
            @(negedge wr_clk);
            init_expected_state();
        end
    endtask

    // Task: Apply read reset
    task apply_rd_reset();
        begin
            rd_reset_n = 0;
            rd_en = 0;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_reset_n = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
        end
    endtask

    // Task: Apply full reset (both domains)
    task apply_full_reset();
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat(2) @(posedge wr_clk);
            repeat(2) @(posedge rd_clk);
            init_expected_state();
        end
    endtask

    // Task: Perform a write operation and update expected state
    // Only writes if DUT full signal is low at the sampling edge
    task do_write(input [W-1:0] data);
        reg dut_full_at_edge;
        begin
            // Drive write signals before clock edge
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            // Sample DUT full at the posedge where write would occur
            dut_full_at_edge = full;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state only if DUT was not full
            if (!dut_full_at_edge) begin
                expected_mem[expected_wr_ptr] = data;
                expected_wr_ptr = expected_wr_ptr + 1;
                if (expected_wr_ptr == DP)
                    expected_wr_ptr = 0;
                // Update full/empty flags
                if (expected_wr_ptr == expected_rd_ptr)
                    expected_full = 1;
                expected_empty = 0;
            end
        end
    endtask

    // Task: Perform a read operation and update expected state
    task do_read();
        reg [W-1:0] read_val;
        reg dut_empty_at_edge;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            dut_empty_at_edge = empty;
            @(negedge rd_clk);
            rd_en = 0;
            if (!dut_empty_at_edge) begin
                read_val = expected_mem[expected_rd_ptr];
                expected_rd_ptr = expected_rd_ptr + 1;
                if (expected_rd_ptr == DP)
                    expected_rd_ptr = 0;
                expected_full = 0;
                if (expected_rd_ptr == expected_wr_ptr)
                    expected_empty = 1;
            end
        end
    endtask

    // Task: Wait for synchronization to settle
    task wait_sync();
        begin
            repeat(10) @(posedge wr_clk);
            repeat(10) @(posedge rd_clk);
        end
    endtask

    // Task: Check that FIFO is empty after reset
    task check_empty_after_reset();
        begin
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reset, empty=%b", empty);
            end
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after reset, full=%b", full);
            end
        end
    endtask

    // Task: Read and verify data from FIFO
    task read_and_verify(input [W-1:0] expected_data);
        reg [W-1:0] actual_data;
        reg dut_empty_at_edge;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            actual_data = rd_data;
            dut_empty_at_edge = empty;
            @(negedge rd_clk);
            rd_en = 0;
            if (dut_empty_at_edge) begin
                $fatal(1, "FAIL: [REQ_WRITE] Attempted read from empty FIFO");
            end
            if (actual_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch. Expected=0x%0h, Got=0x%0h",
                       expected_data, actual_data);
            end
            // Update expected state
            expected_rd_ptr = expected_rd_ptr + 1;
            if (expected_rd_ptr == DP)
                expected_rd_ptr = 0;
            expected_full = 0;
            if (expected_rd_ptr == expected_wr_ptr)
                expected_empty = 1;
        end
    endtask

    // ============================================
    // Test: write_zero
    // Description: Write zero value to FIFO and verify
    // ============================================
    task test_write_zero();
        begin
            $display("Running test_write_zero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write zero
            do_write(8'h00);
            wait_sync();

            // Verify by reading back
            read_and_verify(8'h00);

            $display("PASS: test_write_zero");
        end
    endtask

    // ============================================
    // Test: write_nonzero
    // Description: Write non-zero values to FIFO
    // ============================================
    task test_write_nonzero();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_nonzero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write several non-zero values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                do_write(test_data);
            end
            wait_sync();

            // Read back and verify all values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                read_and_verify(test_data);
            end

            // Verify FIFO is empty after reading all
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty);
            end

            $display("PASS: test_write_nonzero");
        end
    endtask

    // ============================================
    // Test: write_disabled
    // Description: Verify that disabled writes do not
    //              store data or advance write pointer
    // ============================================
    task test_write_disabled();
        reg [W-1:0] first_data;
        reg [W-1:0] second_data;
        begin
            $display("Running test_write_disabled...");
            apply_full_reset();
            check_empty_after_reset();

            // Write first value
            first_data = 8'h3C;
            do_write(first_data);
            wait_sync();

            // Attempt disabled write (wr_en=0)
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 8'hFF;  // This should NOT be written
            @(posedge wr_clk);
            @(negedge wr_clk);
            wait_sync();

            // Write second value (should go to next location)
            second_data = 8'h5A;
            do_write(second_data);
            wait_sync();

            // Read back: first value should be first_data, not the disabled write data
            read_and_verify(first_data);
            read_and_verify(second_data);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty);
            end

            $display("PASS: test_write_disabled");
        end
    endtask

    // ============================================
    // Test: write_last_address
    // Description: Write to the last address of FIFO
    //              and verify wrap-around behavior
    // ============================================
    task test_write_last_address();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_last_address...");
            apply_full_reset();
            check_empty_after_reset();

            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h10 + i;
                do_write(test_data);
            end
            wait_sync();

            // Verify FIFO is full
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing DP entries, full=%b", full);
            end

            // Read one entry to make room
            read_and_verify(8'h10);
            wait_sync();

            // Write to the last address (which should be the one just freed)
            test_data = 8'hFF;
            do_write(test_data);
            wait_sync();

            // Read back remaining entries
            // Expected order: 8'h11, 8'h12, 8'h13, 8'hFF
            read_and_verify(8'h11);
            read_and_verify(8'h12);
            read_and_verify(8'h13);
            read_and_verify(8'hFF);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty);
            end

            $display("PASS: test_write_last_address");
        end
    endtask

    // ============================================
    // Additional test: Write to full FIFO
    // Description: Verify that writing to a full FIFO
    //              does not corrupt data
    // ============================================
    task test_write_to_full();
        integer i;
        reg [W-1:0] test_data;
        reg dut_full_before_write;
        begin
            $display("Running test_write_to_full...");
            apply_full_reset();
            check_empty_after_reset();

            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h20 + i;
                do_write(test_data);
            end
            wait_sync();

            // Verify FIFO is full
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full, full=%b", full);
            end

            // Sample DUT full before attempting illegal write
            @(negedge wr_clk);
            dut_full_before_write = full;
            wr_en = 1;
            wr_data = 8'hFF;  // This should NOT be written
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;
            wait_sync();

            // Verify that DUT was full before the write attempt
            if (dut_full_before_write !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] DUT full signal was not asserted before write to full FIFO");
            end

            // Read back all entries - should be original data, not 0xFF
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h20 + i;
                read_and_verify(test_data);
            end

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty);
            end

            $display("PASS: test_write_to_full");
        end
    endtask

    // ============================================
    // Additional test: Write pointer wrap-around
    // Description: Verify write pointer wraps correctly
    // ============================================
    task test_write_pointer_wrap();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_pointer_wrap...");
            apply_full_reset();
            check_empty_after_reset();

            // Write and read multiple times to exercise wrap-around
            for (i = 0; i < DP * 3; i = i + 1) begin
                test_data = 8'h30 + (i % 256);
                do_write(test_data);
                wait_sync();
                read_and_verify(test_data);
                wait_sync();
            end

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty, empty=%b", empty);
            end

            $display("PASS: test_write_pointer_wrap");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("========================================");
        $display("Starting REQ_WRITE tests for async_fifo");
        $display("========================================");

        // Run all tests
        test_write_zero();
        test_write_nonzero();
        test_write_disabled();
        test_write_last_address();
        test_write_to_full();
        test_write_pointer_wrap();

        $display("========================================");
        $display("PASS: [REQ_WRITE]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WRITE] Simulation timeout - tests did not complete");
    end

endmodule
