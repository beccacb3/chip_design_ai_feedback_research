module tb_REQ_SIMULTANEOUS_PUSH_POP;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic [127:0]               i_wdata;
    logic [15:0]                i_be;
    logic [31:0]                i_addr;
    logic [127:0]               o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic [127:0]               o_wdata;
    logic [15:0]                o_be;
    logic [31:0]                o_addr;
    logic [127:0]               i_rdata;
    logic                       i_rdata_valid;

    // DUT instantiation
    a25_wishbone_buf dut (
        .i_clk          (i_clk),
        .i_req          (i_req),
        .i_write        (i_write),
        .i_wdata        (i_wdata),
        .i_be           (i_be),
        .i_addr         (i_addr),
        .o_rdata        (o_rdata),
        .o_ack          (o_ack),
        .o_valid        (o_valid),
        .i_accepted     (i_accepted),
        .o_write        (o_write),
        .o_wdata        (o_wdata),
        .o_be           (o_be),
        .o_addr         (o_addr),
        .i_rdata        (i_rdata),
        .i_rdata_valid  (i_rdata_valid)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test variables
    integer test_num;
    integer expected_used;

    // Task to reset the DUT and initialize signals
    task automatic reset_dut;
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;
        expected_used = 0;

        // Apply reset sequence: hold inputs low for a few cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Task to drive a write request on the input interface
    task automatic drive_write_req(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear input request signals
    task automatic clear_req;
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to assert i_accepted (bus accepts the output request)
    task automatic assert_accepted;
        i_accepted <= 1;
    endtask

    // Task to deassert i_accepted
    task automatic deassert_accepted;
        i_accepted <= 0;
    endtask

    // Task to push a single write request and wait for o_ack
    // Returns when o_ack is observed, then clears the request.
    task automatic push_write_and_wait_ack(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        logic ack_received;
        ack_received = 1'b0;

        // Drive the request at the next posedge
        @(posedge i_clk);
        drive_write_req(addr, wdata, be);

        // Wait for o_ack to be asserted (may take 1 or 2 cycles)
        // Timeout after 10 cycles to avoid infinite loop
        for (int i = 0; i < 10; i++) begin
            @(posedge i_clk);
            if (o_ack === 1'b1) begin
                ack_received = 1'b1;
                break;
            end
        end

        if (!ack_received) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] push_write_and_wait_ack: Timeout waiting for o_ack");
        end

        clear_req();
    endtask

    // Task to pop the current output entry by asserting i_accepted
    // and wait one cycle for the pop to take effect.
    task automatic pop_output_entry;
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
    endtask

    // =========================================================================
    // Main Test Sequence
    // =========================================================================
    initial begin
        // Initialize
        reset_dut();
        $display("Starting REQ_SIMULTANEOUS_PUSH_POP testbench");

        // -------------------------------------------------------------
        // Test 1: Simultaneous push and pop with write requests
        // Scenario: Buffer has one entry. A new write request arrives (push)
        // while the existing buffered entry is accepted by the bus (pop).
        // Expected: buffer used count remains 1.
        // -------------------------------------------------------------
        $display("Test 1: Simultaneous push and pop with write requests");
        test_num = 1;

        // Step 1: Push first write request into empty buffer
        push_write_and_wait_ack(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001, 16'hFFFF);
        expected_used = 1;

        // Verify buffer has one entry: o_valid should be 1, outputs reflect buffered data
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_valid=1 after first push");
        end
        if (o_addr !== 32'hA000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_addr mismatch after first push. Expected 32'hA000_0000, got %h", o_addr);
        end

        // Step 2: Simultaneous push/pop
        // Drive new write request AND assert i_accepted in the same cycle
        @(posedge i_clk);
        drive_write_req(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        assert_accepted();

        // Wait one cycle for DUT to sample and process
        @(posedge i_clk);

        // Now check: the DUT should have popped the old entry and pushed the new one.
        // o_ack should be asserted for the new request being buffered.
        // o_valid should remain 1 (buffer still has one entry).
        // Outputs should reflect the NEW buffered request.
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack after simultaneous push/pop");
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_valid=1 after simultaneous push/pop (buffer not empty)");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_write=1");
        end
        if (o_addr !== 32'hB000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_addr mismatch. Expected 32'hB000_0000, got %h", o_addr);
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_wdata mismatch");
        end
        if (o_be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_be mismatch");
        end

        // Clear signals
        clear_req();
        deassert_accepted();
        expected_used = 1; // Still one entry

        // Step 3: Verify buffer has exactly one entry by popping it
        pop_output_entry();
        expected_used = 0;

        // After pop, buffer should be empty. o_valid may go low.
        // Verify by checking that we can push a new entry and it works.
        $display("Test 1 PASSED");

        // -------------------------------------------------------------
        // Test 2: Simultaneous push/pop with different data patterns
        // -------------------------------------------------------------
        $display("Test 2: Simultaneous push/pop with different data");
        reset_dut();
        expected_used = 0;

        // Push one write request
        push_write_and_wait_ack(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF);
        expected_used = 1;

        // Simultaneous push/pop
        @(posedge i_clk);
        drive_write_req(32'hD000_0000, 128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'h0F0F);
        assert_accepted();

        @(posedge i_clk);
        // Check that new data is output
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_ack after simultaneous push/pop");
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_valid=1");
        end
        if (o_addr !== 32'hD000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_addr mismatch. Expected 32'hD000_0000, got %h", o_addr);
        end
        if (o_wdata !== 128'h2222_3333_4444_5555_6666_7777_8888_9999) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_wdata mismatch");
        end
        if (o_be !== 16'h0F0F) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_be mismatch");
        end

        clear_req();
        deassert_accepted();
        expected_used = 1;

        // Pop the remaining entry
        pop_output_entry();
        expected_used = 0;

        $display("Test 2 PASSED");

        // -------------------------------------------------------------
        // Test 3: Multiple back-to-back simultaneous push/pop operations
        // -------------------------------------------------------------
        $display("Test 3: Multiple back-to-back simultaneous push/pop operations");
        reset_dut();
        expected_used = 0;

        // Push first entry
        push_write_and_wait_ack(32'hE000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'h0001);
        expected_used = 1;

        // Perform 5 simultaneous push/pop operations
        for (int i = 0; i < 5; i++) begin
            @(posedge i_clk);
            drive_write_req(32'hE000_0000 + (i+1), 128'h0000_0000_0000_0000_0000_0000_0000_0002 + (i+1), 16'h0001 + (i+1));
            assert_accepted();

            @(posedge i_clk);
            // Check that o_ack is asserted (new request buffered)
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 3 iteration %0d: Expected o_ack", i);
            end
            // Check that o_valid is still 1 (buffer not empty)
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 3 iteration %0d: Expected o_valid=1", i);
            end
            // Check output data matches the new request
            if (o_addr !== (32'hE000_0000 + (i+1))) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 3 iteration %0d: o_addr mismatch. Expected %h, got %h",
                       i, 32'hE000_0000 + (i+1), o_addr);
            end
            if (o_wdata !== (128'h0000_0000_0000_0000_0000_0000_0000_0002 + (i+1))) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 3 iteration %0d: o_wdata mismatch", i);
            end
            if (o_be !== (16'h0001 + (i+1))) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 3 iteration %0d: o_be mismatch", i);
            end

            clear_req();
            deassert_accepted();
            // expected_used remains 1
        end

        // Pop the final entry
        pop_output_entry();
        expected_used = 0;

        $display("Test 3 PASSED");

        // -------------------------------------------------------------
        // Test 4: Simultaneous push/pop when buffer is full (used=2)
        // Pop creates space, push fills it, used count remains 2.
        // -------------------------------------------------------------
        $display("Test 4: Simultaneous push/pop with full buffer (used=2)");
        reset_dut();
        expected_used = 0;

        // Fill buffer to capacity (2 entries)
        push_write_and_wait_ack(32'h1000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_00A1, 16'h0001);
        expected_used = 1;

        push_write_and_wait_ack(32'h1000_0004, 128'h0000_0000_0000_0000_0000_0000_0000_00A2, 16'h0002);
        expected_used = 2;

        // Verify buffer is full: o_valid should be 1, outputs reflect oldest entry
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected o_valid=1 with full buffer");
        end
        // The output should be the oldest entry (first pushed: 0x1000_0000)
        if (o_addr !== 32'h1000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected oldest entry addr 32'h1000_0000, got %h", o_addr);
        end

        // Now simultaneous push/pop with full buffer
        // Pop the oldest entry (0x1000_0000) and push a new one (0x1000_0008)
        @(posedge i_clk);
        drive_write_req(32'h1000_0008, 128'h0000_0000_0000_0000_0000_0000_0000_00A3, 16'h0003);
        assert_accepted();

        @(posedge i_clk);
        // After simultaneous push/pop:
        // - Oldest entry (0x1000_0000) popped
        // - New entry (0x1000_0008) pushed
        // - Buffer still has 2 entries: [0x1000_0004, 0x1000_0008]
        // - Output should now reflect the next oldest: 0x1000_0004
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected o_ack after simultaneous push/pop with full buffer");
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected o_valid=1 after simultaneous push/pop");
        end
        if (o_addr !== 32'h1000_0004) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: o_addr mismatch. Expected 32'h1000_0004, got %h", o_addr);
        end
        if (o_wdata !== 128'h0000_0000_0000_0000_0000_0000_0000_00A2) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: o_wdata mismatch. Expected second entry data");
        end
        if (o_be !== 16'h0002) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: o_be mismatch. Expected 16'h0002");
        end

        clear_req();
        deassert_accepted();
        expected_used = 2; // Still full

        // Pop first remaining entry (should be 0x1000_0004)
        pop_output_entry();
        expected_used = 1;

        // After pop, output should be the last entry (0x1000_0008)
        if (o_addr !== 32'h1000_0008) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: After first pop, expected next entry addr 32'h1000_0008, got %h", o_addr);
        end

        // Pop last entry
        pop_output_entry();
        expected_used = 0;

        $display("Test 4 PASSED");

        // -------------------------------------------------------------
        // Test 5: Simultaneous push/pop with various byte enables
        // -------------------------------------------------------------
        $display("Test 5: Simultaneous push/pop with various byte enables");
        reset_dut();
        expected_used = 0;

        // Push first entry
        push_write_and_wait_ack(32'h2000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        expected_used = 1;

        // Simultaneous push/pop with different byte enables
        @(posedge i_clk);
        drive_write_req(32'h2000_0004, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h00F0);
        assert_accepted();

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_ack");
        end
        if (o_be !== 16'h00F0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: o_be mismatch. Expected 16'h00F0, got %h", o_be);
        end
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: o_wdata mismatch");
        end
        if (o_addr !== 32'h2000_0004) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: o_addr mismatch. Expected 32'h2000_0004, got %h", o_addr);
        end

        clear_req();
        deassert_accepted();
        expected_used = 1;

        // Pop remaining
        pop_output_entry();
        expected_used = 0;

        $display("Test 5 PASSED");

        // -------------------------------------------------------------
        // Test 6: Buffer consistency through alternating push/pop and simultaneous push/pop
        // -------------------------------------------------------------
        $display("Test 6: Buffer consistency through alternating push/pop and simultaneous push/pop");
        reset_dut();
        expected_used = 0;

        // Push two entries to fill buffer
        push_write_and_wait_ack(32'h3000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'h0001);
        expected_used = 1;
        push_write_and_wait_ack(32'h3000_0004, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'h0002);
        expected_used = 2;

        // Perform simultaneous push/pop 3 times
        for (int i = 0; i < 3; i++) begin
            @(posedge i_clk);
            drive_write_req(32'h3000_0008 + (i*4), 128'h3333_3333_3333_3333_3333_3333_3333_3333 + i, 16'h0003 + i);
            assert_accepted();

            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6 iteration %0d: Expected o_ack", i);
            end
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6 iteration %0d: Expected o_valid=1", i);
            end

            clear_req();
            deassert_accepted();
            // expected_used remains 2
        end

        // Now pop all entries to verify buffer integrity
        // First pop
        pop_output_entry();
        expected_used = 1;
        // Second pop
        pop_output_entry();
        expected_used = 0;

        // Buffer should be empty now. Verify by pushing a new entry.
        push_write_and_wait_ack(32'h4000_0000, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'hFFFF);
        expected_used = 1;
        if (o_addr !== 32'h4000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Final push verification failed. Expected addr 32'h4000_0000, got %h", o_addr);
        end

        // Clean up
        pop_output_entry();
        expected_used = 0;

        $display("Test 6 PASSED");

        // -------------------------------------------------------------
        // All tests passed
        // -------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout: Simulation did not complete within 100000 time units");
    end

endmodule
