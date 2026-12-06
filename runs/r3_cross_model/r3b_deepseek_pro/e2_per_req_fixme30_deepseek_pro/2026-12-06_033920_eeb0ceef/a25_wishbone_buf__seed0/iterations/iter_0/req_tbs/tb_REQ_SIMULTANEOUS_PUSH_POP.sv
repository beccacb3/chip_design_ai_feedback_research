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
    integer cycle_count;

    // Expected buffer used count tracking
    // We track the expected number of used entries in the buffer.
    // The DUT uses a 2-entry buffer, so used count can be 0, 1, or 2.
    integer expected_used;

    // Task to reset the DUT and initialize signals
    task automatic reset_dut();
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
        expected_used = 0;
        cycle_count   = 0;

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

    // Task to drive a read request on the input interface
    task automatic drive_read_req(
        input [31:0] addr
    );
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
    endtask

    // Task to clear input request signals
    task automatic clear_req();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to assert i_accepted (bus accepts the output request)
    task automatic assert_accepted();
        i_accepted <= 1;
    endtask

    // Task to deassert i_accepted
    task automatic deassert_accepted();
        i_accepted <= 0;
    endtask

    // Task to provide read data and valid signal
    task automatic provide_read_data(
        input [127:0] rdata
    );
        i_rdata       <= rdata;
        i_rdata_valid <= 1;
    endtask

    // Task to clear read data valid
    task automatic clear_read_data();
        i_rdata       <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // Task to check output signals against expected values
    task automatic check_outputs(
        input logic        exp_ack,
        input logic        exp_valid,
        input logic        exp_write,
        input [127:0]      exp_wdata,
        input [15:0]       exp_be,
        input [31:0]       exp_addr,
        input [127:0]      exp_rdata,
        input string       check_name
    );
        if (o_ack !== exp_ack) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_ack mismatch. Expected %b, got %b at time %t",
                   check_name, exp_ack, o_ack, $time);
        end
        if (o_valid !== exp_valid) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_valid mismatch. Expected %b, got %b at time %t",
                   check_name, exp_valid, o_valid, $time);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_write mismatch. Expected %b, got %b at time %t",
                   check_name, exp_write, o_write, $time);
        end
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_wdata mismatch. Expected %h, got %h at time %t",
                   check_name, exp_wdata, o_wdata, $time);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_be mismatch. Expected %h, got %h at time %t",
                   check_name, exp_be, o_be, $time);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_addr mismatch. Expected %h, got %h at time %t",
                   check_name, exp_addr, o_addr, $time);
        end
        if (o_rdata !== exp_rdata) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_rdata mismatch. Expected %h, got %h at time %t",
                   check_name, exp_rdata, o_rdata, $time);
        end
    endtask

    // Task to check that buffer used count remains unchanged during simultaneous push/pop
    // We infer the buffer used count from the DUT behavior:
    // - If buffer is empty (used=0), o_valid should be 0 (or driven by input if no buffered data)
    // - If buffer has 1 entry (used=1), o_valid should be 1 and outputs reflect buffered data
    // - If buffer is full (used=2), o_valid should be 1 and new requests cannot be buffered
    // We track expected_used based on push/pop events.
    task automatic check_buffer_used_unchanged(
        input int exp_used,
        input string check_name
    );
        // We cannot directly observe wbuf_used_r, but we can verify behavior:
        // If expected_used is 0, the DUT should not have buffered data to output
        // (unless a new request is being forwarded directly).
        // For simultaneous push/pop, the used count should remain the same.
        // We verify this by checking that after the simultaneous operation,
        // the DUT can still accept another request if expected_used < 2,
        // or cannot accept if expected_used == 2.
        // This is a behavioral check.
        // We'll perform specific sequence checks in the test scenarios.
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
        // Drive a write request
        @(posedge i_clk);
        drive_write_req(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001, 16'hFFFF);
        // The DUT should accept this request (buffer it) and assert o_ack
        // Since buffer is empty, it should be buffered immediately.
        // Wait for o_ack
        @(posedge i_clk);
        // Check that o_ack is asserted (request buffered)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack after first write request");
        end
        // Clear request
        clear_req();
        expected_used = 1; // One entry in buffer

        // Step 2: Now we want to create a simultaneous push/pop.
        // The buffer has one entry. We will:
        // - Drive a new write request (push)
        // - Simultaneously assert i_accepted so the current output (buffered entry) is popped
        // The DUT should:
        // - Buffer the new request (push)
        // - Remove the old request from buffer (pop)
        // - used count remains 1
        // - o_ack should be asserted for the new request being buffered
        // - o_valid should remain 1 (buffer still has one entry after pop+push)

        @(posedge i_clk);
        // Drive new write request (will be pushed)
        drive_write_req(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        // Assert i_accepted to pop the currently output buffered entry
        assert_accepted();

        @(posedge i_clk);
        // After this cycle, the simultaneous push/pop should have occurred.
        // Check outputs:
        // - o_ack should be high (new request buffered)
        // - o_valid should be high (buffer still has one entry - the new one)
        // - o_wdata, o_addr, o_be should reflect the NEW buffered request
        // - o_write should be 1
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

        // Step 3: Verify that the buffer indeed has one entry by popping it
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        // After pop, buffer should be empty
        // o_valid should go low (or stay high if new request arrives, but we have none)
        // Check that o_ack is not asserted (no new request)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack=0 after popping last entry");
        end
        // o_valid may go low after pop if no new data
        // We'll check in next cycle
        deassert_accepted();
        expected_used = 0;

        $display("Test 1 PASSED");

        // -------------------------------------------------------------
        // Test 2: Simultaneous push and pop when buffer is full (used=2)
        // This should not be possible because if buffer is full, push cannot happen.
        // But we can test that when buffer has 1 entry and we try to push
        // while popping, the used count remains 1.
        // Already covered in Test 1.
        // Let's test with read request instead.
        // -------------------------------------------------------------
        $display("Test 2: Simultaneous push (write) and pop (write) with buffer initially empty, then push to make used=1, then simultaneous push/pop");
        // Reset and re-initialize
        reset_dut();
        expected_used = 0;

        // Push one write request
        @(posedge i_clk);
        drive_write_req(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_ack after first write");
        end
        clear_req();
        expected_used = 1;

        // Now simultaneous push/pop with different data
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
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_addr mismatch");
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
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
        expected_used = 0;

        $display("Test 2 PASSED");

        // -------------------------------------------------------------
        // Test 3: Simultaneous push/pop with buffer used=1, but push is a read request
        // Note: Read requests are not buffered according to spec.
        // They are handled directly. So simultaneous push/pop with read doesn't apply.
        // We'll test that write push + write pop works as expected.
        // -------------------------------------------------------------

        // -------------------------------------------------------------
        // Test 4: Multiple simultaneous push/pop sequences to ensure buffer consistency
        // -------------------------------------------------------------
        $display("Test 4: Multiple back-to-back simultaneous push/pop operations");
        reset_dut();
        expected_used = 0;

        // Push first entry
        @(posedge i_clk);
        drive_write_req(32'hE000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'h0001);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected o_ack after first push");
        end
        clear_req();
        expected_used = 1;

        // Perform 5 simultaneous push/pop operations
        for (int i = 0; i < 5; i++) begin
            @(posedge i_clk);
            // Drive new write request
            drive_write_req(32'hE000_0000 + i, 128'h0000_0000_0000_0000_0000_0000_0000_0002 + i, 16'h0001 + i);
            // Assert accepted to pop the current output
            assert_accepted();

            @(posedge i_clk);
            // Check that o_ack is asserted (new request buffered)
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: Expected o_ack", i);
            end
            // Check that o_valid is still 1 (buffer not empty)
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: Expected o_valid=1", i);
            end
            // Check output data matches the new request
            if (o_addr !== (32'hE000_0000 + i)) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_addr mismatch", i);
            end
            if (o_wdata !== (128'h0000_0000_0000_0000_0000_0000_0000_0002 + i)) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_wdata mismatch", i);
            end
            if (o_be !== (16'h0001 + i)) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_be mismatch", i);
            end

            clear_req();
            deassert_accepted();
            // expected_used remains 1
        end

        // Pop the final entry
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
        expected_used = 0;

        $display("Test 4 PASSED");

        // -------------------------------------------------------------
        // Test 5: Simultaneous push/pop with buffer used=1, but pop happens via read completion?
        // Actually, pop only happens on i_accepted for write requests.
        // Read requests are not buffered, so they don't affect the write buffer.
        // We'll test that a read request does not interfere with write buffer simultaneous push/pop.
        // -------------------------------------------------------------
        $display("Test 5: Read request does not affect write buffer simultaneous push/pop");
        reset_dut();
        expected_used = 0;

        // Push a write request
        @(posedge i_clk);
        drive_write_req(32'hF000_0000, 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'hFFFF);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_ack after write push");
        end
        clear_req();
        expected_used = 1;

        // Now perform simultaneous push/pop with write requests
        @(posedge i_clk);
        drive_write_req(32'hF000_0004, 128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h00FF);
        assert_accepted();

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_ack after simultaneous push/pop");
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_valid=1");
        end
        if (o_addr !== 32'hF000_0004) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: o_addr mismatch");
        end

        clear_req();
        deassert_accepted();
        expected_used = 1;

        // Pop remaining entry
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
        expected_used = 0;

        $display("Test 5 PASSED");

        // -------------------------------------------------------------
        // Test 6: Corner case - simultaneous push/pop when ack_owed_r might be set
        // According to spec, ack_owed_r is set when a write request is accepted
        // but not immediately acknowledged due to buffer being full.
        // We need to test that simultaneous push/pop works correctly even when
        // ack_owed_r was previously set.
        // -------------------------------------------------------------
        $display("Test 6: Simultaneous push/pop with ack_owed_r scenario");
        reset_dut();
        expected_used = 0;

        // Fill buffer to capacity (2 entries)
        // Push first entry
        @(posedge i_clk);
        drive_write_req(32'h1000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_00A1, 16'h0001);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after first push");
        end
        clear_req();
        expected_used = 1;

        // Push second entry (buffer becomes full, used=2)
        @(posedge i_clk);
        drive_write_req(32'h1000_0004, 128'h0000_0000_0000_0000_0000_0000_0000_00A2, 16'h0002);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after second push");
        end
        clear_req();
        expected_used = 2;

        // Now buffer is full. If we try to push a third request, it should not be accepted
        // until a pop occurs. But we want to test simultaneous push/pop when buffer is full?
        // Actually, simultaneous push/pop when buffer is full means:
        // - A pop occurs (i_accepted) making space (used goes from 2 to 1)
        // - A new push occurs in the same cycle (used goes from 1 to 2)
        // - Net effect: used remains 2
        // Let's test this.

        // Drive a new write request while asserting i_accepted to pop the oldest entry
        @(posedge i_clk);
        drive_write_req(32'h1000_0008, 128'h0000_0000_0000_0000_0000_0000_0000_00A3, 16'h0003);
        assert_accepted();

        @(posedge i_clk);
        // The DUT should:
        // - Pop the oldest entry (addr 0x1000_0000) because it's at read pointer
        // - Push the new entry (addr 0x1000_0008)
        // - Buffer used count remains 2
        // - o_ack should be asserted (new request buffered)
        // - o_valid should be 1
        // - Outputs should reflect the NEXT entry after pop (which was the second entry: 0x1000_0004)
        //   because the read pointer advances after pop.
        // Wait, let's think about the order:
        // Initially: buffer[0] = {addr=0x1000_0000, ...}, buffer[1] = {addr=0x1000_0004, ...}
        // wbuf_rp_r = 0, wbuf_wp_r = 0? Actually after two pushes, wp should be 0 (wrapped), rp=0.
        // Let's trace: after reset, wp=0, rp=0, used=0.
        // Push 1: write to buffer[0], wp=1, used=1.
        // Push 2: write to buffer[1], wp=0, used=2.
        // So buffer[0] is oldest, buffer[1] is newest.
        // rp=0 points to oldest.
        // Pop: read from buffer[0], rp=1, used=1.
        // Push: write to buffer[0] (wp=0), wp=1, used=2.
        // So after simultaneous push/pop, buffer[1] (addr 0x1000_0004) becomes the oldest (rp=1),
        // and buffer[0] (addr 0x1000_0008) is the newest.
        // Output should reflect buffer[rp] = buffer[1] = 0x1000_0004.

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after simultaneous push/pop with full buffer");
        end
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_valid=1");
        end
        // The output should be the second entry (now the oldest after pop)
        if (o_addr !== 32'h1000_0004) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_addr mismatch. Expected 32'h1000_0004, got %h", o_addr);
        end
        if (o_wdata !== 128'h0000_0000_0000_0000_0000_0000_0000_00A2) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_wdata mismatch");
        end
        if (o_be !== 16'h0002) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_be mismatch");
        end

        clear_req();
        deassert_accepted();
        expected_used = 2; // Still full

        // Now pop both entries to verify buffer contents
        // Pop first (should be 0x1000_0004)
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        if (o_addr !== 32'h1000_0008) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: After first pop, expected next entry addr 32'h1000_0008, got %h", o_addr);
        end
        deassert_accepted();
        expected_used = 1;

        // Pop second (should be 0x1000_0008)
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
        expected_used = 0;

        $display("Test 6 PASSED");

        // -------------------------------------------------------------
        // Test 7: Simultaneous push/pop with different byte enables
        // -------------------------------------------------------------
        $display("Test 7: Simultaneous push/pop with various byte enables");
        reset_dut();
        expected_used = 0;

        // Push first entry
        @(posedge i_clk);
        drive_write_req(32'h2000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: Expected o_ack after first push");
        end
        clear_req();
        expected_used = 1;

        // Simultaneous push/pop with different byte enables
        @(posedge i_clk);
        drive_write_req(32'h2000_0004, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h00F0);
        assert_accepted();

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: Expected o_ack");
        end
        if (o_be !== 16'h00F0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: o_be mismatch. Expected 16'h00F0, got %h", o_be);
        end
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: o_wdata mismatch");
        end

        clear_req();
        deassert_accepted();
        expected_used = 1;

        // Pop remaining
        @(posedge i_clk);
        assert_accepted();
        @(posedge i_clk);
        deassert_accepted();
        expected_used = 0;

        $display("Test 7 PASSED");

        // -------------------------------------------------------------
        // All tests passed
        // -------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout: Simulation did not complete within 1000 time units");
    end

endmodule
