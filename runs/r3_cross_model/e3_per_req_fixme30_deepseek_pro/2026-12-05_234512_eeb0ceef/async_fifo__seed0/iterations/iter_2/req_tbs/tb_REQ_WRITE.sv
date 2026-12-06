// Testbench for REQ_WRITE: Verifies write operations of async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

`timescale 1ns / 1ps

module tb_REQ_WRITE;

    // DUT parameters matching specification defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = (DP == 2)   ? 1 : 
                    (DP == 4)   ? 2 :
                    (DP == 8)   ? 3 :
                    (DP == 16)  ? 4 :
                    (DP == 32)  ? 5 :
                    (DP == 64)  ? 6 :
                    (DP == 128) ? 7 :
                    (DP == 256) ? 8 : 0;

    // DUT signals
    logic                    wr_clk;
    logic                    wr_reset_n;
    logic                    wr_en;
    logic [W-1:0]            wr_data;
    logic                    full;
    logic                    afull;
    logic                    rd_clk;
    logic                    rd_reset_n;
    logic                    rd_en;
    logic                    empty;
    logic                    aempty;
    logic [W-1:0]            rd_data;

    // Testbench control
    integer                  i;
    integer                  errors;

    // Expected state tracking
    logic [W-1:0]            expected_mem [0:DP-1];
    logic [AW:0]             expected_wr_ptr;  // extra bit for full detection
    logic [AW:0]             expected_rd_ptr;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock

    // Task: Initialize all signals
    task automatic init_signals();
        wr_clk = 0;
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = '0;
        rd_clk = 0;
        rd_reset_n = 0;
        rd_en = 0;
        errors = 0;
    endtask

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        @(negedge wr_clk);
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        @(negedge rd_clk);
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Apply full system reset
    task automatic apply_system_reset();
        fork
            apply_write_reset();
            apply_read_reset();
        join
        // Clear expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task: Wait for write-to-read synchronization
    // After a write, the write pointer must propagate through
    // the 2-stage synchronizer to the read domain.
    task automatic wait_write_sync();
        integer sync_cycles;
        for (sync_cycles = 0; sync_cycles < 6; sync_cycles++) begin
            @(negedge rd_clk);
        end
    endtask

    // Task: Wait for read-to-write synchronization
    // After a read, the read pointer must propagate through
    // the 2-stage synchronizer to the write domain.
    task automatic wait_read_sync();
        integer sync_cycles;
        for (sync_cycles = 0; sync_cycles < 6; sync_cycles++) begin
            @(negedge wr_clk);
        end
    endtask

    // Task: Wait until FIFO is not empty on read side
    task automatic wait_not_empty();
        integer timeout;
        timeout = 0;
        while (empty === 1'b1 && timeout < 100) begin
            @(negedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_WRITE] Timeout waiting for FIFO to become non-empty");
        end
    endtask

    // Task: Wait until FIFO is not full on write side
    task automatic wait_not_full();
        integer timeout;
        timeout = 0;
        while (full === 1'b1 && timeout < 100) begin
            @(negedge wr_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_WRITE] Timeout waiting for FIFO to become non-full");
        end
    endtask

    // Function: Check if FIFO is full based on expected pointers
    function automatic logic is_full(
        input logic [AW:0] wr_ptr,
        input logic [AW:0] rd_ptr
    );
        return (wr_ptr[AW-1:0] == rd_ptr[AW-1:0]) && (wr_ptr[AW] != rd_ptr[AW]);
    endfunction

    // Function: Check if FIFO is empty based on expected pointers
    function automatic logic is_empty(
        input logic [AW:0] wr_ptr,
        input logic [AW:0] rd_ptr
    );
        return (wr_ptr == rd_ptr);
    endfunction

    // Task: Perform a write operation and check results
    task automatic do_write(
        input logic [W-1:0] data,
        input logic         enable,
        input string        scenario_name
    );
        logic [AW:0] prev_wr_ptr;
        logic        write_should_succeed;
        logic [AW:0] wr_ptr_bits;
        logic [AW:0] rd_ptr_bits;

        prev_wr_ptr = expected_wr_ptr;

        // Determine if write should succeed
        wr_ptr_bits = expected_wr_ptr;
        rd_ptr_bits = expected_rd_ptr;
        write_should_succeed = enable && !is_full(wr_ptr_bits, rd_ptr_bits);

        @(negedge wr_clk);
        wr_en <= enable;
        wr_data <= data;

        @(negedge wr_clk);
        wr_en <= 0;

        // Wait for write to settle
        @(negedge wr_clk);

        if (write_should_succeed) begin
            // Update expected state
            expected_mem[prev_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = prev_wr_ptr + 1'b1;

            // Verify full flag
            wr_ptr_bits = expected_wr_ptr;
            rd_ptr_bits = expected_rd_ptr;
            if (is_full(wr_ptr_bits, rd_ptr_bits)) begin
                if (full !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_WRITE] %s: Expected full=1 after write, got full=%b", 
                           scenario_name, full);
                end
            end else begin
                if (full !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_WRITE] %s: Expected full=0 after write, got full=%b", 
                           scenario_name, full);
                end
            end
        end else begin
            // Write should not have occurred
            if (enable && full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: Write should have been blocked but full=%b", 
                       scenario_name, full);
            end
            // Pointer should not change
            if (expected_wr_ptr !== prev_wr_ptr) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: Write pointer changed unexpectedly", scenario_name);
            end
        end
    endtask

    // Task: Read from FIFO and return actual DUT rd_data value
    task automatic do_read(
        output logic [W-1:0] data
    );
        logic [AW:0] prev_rd_ptr;
        logic [AW:0] wr_ptr_bits;
        logic [AW:0] rd_ptr_bits;

        // Wait for synchronization and ensure FIFO is not empty
        wait_not_empty();

        prev_rd_ptr = expected_rd_ptr;

        // Check that FIFO is not empty before reading
        wr_ptr_bits = expected_wr_ptr;
        rd_ptr_bits = expected_rd_ptr;
        if (is_empty(wr_ptr_bits, rd_ptr_bits)) begin
            $fatal(1, "FAIL: [REQ_WRITE] Attempted read from empty FIFO");
        end

        // Assert rd_en on negedge, data will be available after this cycle
        @(negedge rd_clk);
        rd_en <= 1;

        // Deassert rd_en on next negedge, capture rd_data at this edge
        @(negedge rd_clk);
        rd_en <= 0;
        data = rd_data;

        // Update expected state
        expected_rd_ptr = prev_rd_ptr + 1'b1;
    endtask

    // Task: Verify read data matches expected value
    task automatic verify_read_data(
        input logic [W-1:0] actual,
        input logic [W-1:0] expected,
        input string        scenario_name
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE] %s: Read data mismatch. Expected %h, got %h", 
                   scenario_name, expected, actual);
        end
    endtask

    // Task: Verify FIFO empty after reading all entries
    task automatic verify_fifo_empty();
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty but empty=%b", empty);
        end
    endtask

    // Main test sequence
    initial begin
        logic [W-1:0] readback_data;
        logic [W-1:0] expected_data;

        init_signals();
        apply_system_reset();

        $display("==============================================");
        $display("Starting REQ_WRITE tests");
        $display("==============================================");

        // Test 1: write_zero
        $display("Test 1: write_zero - Write zero value to FIFO");
        begin
            do_write(8'h00, 1'b1, "write_zero");
            // Wait for write to synchronize to read domain
            wait_write_sync();
            // Read back and verify
            do_read(readback_data);
            expected_data = 8'h00;
            verify_read_data(readback_data, expected_data, "write_zero");
            verify_fifo_empty();
            $display("  PASS: write_zero");
        end

        // Test 2: write_nonzero
        $display("Test 2: write_nonzero - Write non-zero values to FIFO");
        begin
            // Write several non-zero values
            for (i = 0; i < DP; i++) begin
                do_write(8'hA0 + i[7:0], 1'b1, $sformatf("write_nonzero_%0d", i));
            end
            // Wait for all writes to synchronize
            wait_write_sync();
            // Read back and verify all
            for (i = 0; i < DP; i++) begin
                do_read(readback_data);
                expected_data = 8'hA0 + i[7:0];
                verify_read_data(readback_data, expected_data, $sformatf("write_nonzero_read_%0d", i));
            end
            verify_fifo_empty();
            $display("  PASS: write_nonzero");
        end

        // Test 3: write_disabled
        $display("Test 3: write_disabled - Disabled writes should not store data");
        begin
            // Write a value with enable=0
            do_write(8'hFF, 1'b0, "write_disabled_1");
            // Write another value with enable=0
            do_write(8'hEE, 1'b0, "write_disabled_2");
            // Now write a valid value
            do_write(8'h55, 1'b1, "write_disabled_valid");
            // Wait for write to synchronize
            wait_write_sync();
            // Read back - should get 0x55, not 0xFF or 0xEE
            do_read(readback_data);
            expected_data = 8'h55;
            verify_read_data(readback_data, expected_data, "write_disabled_read");
            verify_fifo_empty();
            $display("  PASS: write_disabled");
        end

        // Test 4: write_last_address
        $display("Test 4: write_last_address - Write to last address and verify wraparound");
        begin
            // Fill FIFO completely
            for (i = 0; i < DP; i++) begin
                do_write(8'h10 + i[7:0], 1'b1, $sformatf("write_last_fill_%0d", i));
            end

            // Verify full is asserted
            @(negedge wr_clk);
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full, full=%b", full);
            end

            // Attempt write when full - should be blocked
            do_write(8'hFF, 1'b1, "write_last_full_blocked");

            // Wait for writes to synchronize to read domain
            wait_write_sync();

            // Read all entries to verify data integrity
            for (i = 0; i < DP; i++) begin
                do_read(readback_data);
                expected_data = 8'h10 + i[7:0];
                verify_read_data(readback_data, expected_data, $sformatf("write_last_read_%0d", i));
            end
            verify_fifo_empty();

            // Now test wraparound: write DP+2 entries, reading some in between
            // Write 2 entries
            do_write(8'hC0, 1'b1, "write_wrap_0");
            do_write(8'hC1, 1'b1, "write_wrap_1");
            // Wait for writes to synchronize
            wait_write_sync();
            // Read 1 entry
            do_read(readback_data);
            expected_data = 8'hC0;
            verify_read_data(readback_data, expected_data, "write_wrap_read_0");
            // Wait for read pointer to synchronize back to write domain
            wait_read_sync();
            // Write 2 more (should wrap around)
            do_write(8'hC2, 1'b1, "write_wrap_2");
            do_write(8'hC3, 1'b1, "write_wrap_3");
            // Wait for writes to synchronize
            wait_write_sync();
            // Read remaining 3 entries
            do_read(readback_data);
            expected_data = 8'hC1;
            verify_read_data(readback_data, expected_data, "write_wrap_read_1");
            do_read(readback_data);
            expected_data = 8'hC2;
            verify_read_data(readback_data, expected_data, "write_wrap_read_2");
            do_read(readback_data);
            expected_data = 8'hC3;
            verify_read_data(readback_data, expected_data, "write_wrap_read_3");
            verify_fifo_empty();

            $display("  PASS: write_last_address");
        end

        // Test 5: Additional corner case - write after reset
        $display("Test 5: write_after_reset - Verify write behavior after reset");
        begin
            apply_system_reset();
            // Verify empty after reset
            @(negedge rd_clk);
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] write_after_reset: FIFO should be empty after reset, empty=%b", empty);
            end
            // Write and verify
            do_write(8'hAB, 1'b1, "write_after_reset");
            wait_write_sync();
            do_read(readback_data);
            expected_data = 8'hAB;
            verify_read_data(readback_data, expected_data, "write_after_reset_read");
            verify_fifo_empty();
            $display("  PASS: write_after_reset");
        end

        // Test 6: Multiple writes with alternating enable
        $display("Test 6: write_alternating_enable - Alternate enable between writes");
        begin
            do_write(8'h11, 1'b1, "alt_en_1");
            do_write(8'h22, 1'b0, "alt_en_2_disabled");
            do_write(8'h33, 1'b1, "alt_en_3");
            do_write(8'h44, 1'b0, "alt_en_4_disabled");
            do_write(8'h55, 1'b1, "alt_en_5");

            // Wait for writes to synchronize
            wait_write_sync();

            // Should only have 3 valid entries: 0x11, 0x33, 0x55
            do_read(readback_data);
            expected_data = 8'h11;
            verify_read_data(readback_data, expected_data, "alt_en_read_1");
            do_read(readback_data);
            expected_data = 8'h33;
            verify_read_data(readback_data, expected_data, "alt_en_read_2");
            do_read(readback_data);
            expected_data = 8'h55;
            verify_read_data(readback_data, expected_data, "alt_en_read_3");
            verify_fifo_empty();
            $display("  PASS: write_alternating_enable");
        end

        // All tests passed
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WRITE] Simulation timeout - tests did not complete");
    end

endmodule
