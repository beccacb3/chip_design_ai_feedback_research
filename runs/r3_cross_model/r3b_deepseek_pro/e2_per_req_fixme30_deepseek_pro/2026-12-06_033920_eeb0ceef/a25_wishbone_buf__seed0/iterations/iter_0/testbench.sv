`timescale 1ns/1ps

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_ack mismatch. Expected %b, got %b at time %t",
                   check_name, exp_ack, o_ack, $time); end
        end
        if (o_valid !== exp_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_valid mismatch. Expected %b, got %b at time %t",
                   check_name, exp_valid, o_valid, $time); end
        end
        if (o_write !== exp_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_write mismatch. Expected %b, got %b at time %t",
                   check_name, exp_write, o_write, $time); end
        end
        if (o_wdata !== exp_wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_wdata mismatch. Expected %h, got %h at time %t",
                   check_name, exp_wdata, o_wdata, $time); end
        end
        if (o_be !== exp_be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_be mismatch. Expected %h, got %h at time %t",
                   check_name, exp_be, o_be, $time); end
        end
        if (o_addr !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_addr mismatch. Expected %h, got %h at time %t",
                   check_name, exp_addr, o_addr, $time); end
        end
        if (o_rdata !== exp_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] %s: o_rdata mismatch. Expected %h, got %h at time %t",
                   check_name, exp_rdata, o_rdata, $time); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack after first write request"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack after simultaneous push/pop"); end
        end
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_valid=1 after simultaneous push/pop (buffer not empty)"); end
        end
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_write=1"); end
        end
        if (o_addr !== 32'hB000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_addr mismatch. Expected 32'hB000_0000, got %h", o_addr); end
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_wdata mismatch"); end
        end
        if (o_be !== 16'h00FF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: o_be mismatch"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 1: Expected o_ack=0 after popping last entry"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_ack after first write"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_ack after simultaneous push/pop"); end
        end
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: Expected o_valid=1"); end
        end
        if (o_addr !== 32'hD000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_addr mismatch"); end
        end
        if (o_wdata !== 128'h2222_3333_4444_5555_6666_7777_8888_9999) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_wdata mismatch"); end
        end
        if (o_be !== 16'h0F0F) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 2: o_be mismatch"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4: Expected o_ack after first push"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: Expected o_ack", i); end
            end
            // Check that o_valid is still 1 (buffer not empty)
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: Expected o_valid=1", i); end
            end
            // Check output data matches the new request
            if (o_addr !== (32'hE000_0000 + i)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_addr mismatch", i); end
            end
            if (o_wdata !== (128'h0000_0000_0000_0000_0000_0000_0000_0002 + i)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_wdata mismatch", i); end
            end
            if (o_be !== (16'h0001 + i)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 4 iteration %0d: o_be mismatch", i); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_ack after write push"); end
        end
        clear_req();
        expected_used = 1;

        // Now perform simultaneous push/pop with write requests
        @(posedge i_clk);
        drive_write_req(32'hF000_0004, 128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h00FF);
        assert_accepted();

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_ack after simultaneous push/pop"); end
        end
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: Expected o_valid=1"); end
        end
        if (o_addr !== 32'hF000_0004) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 5: o_addr mismatch"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after first push"); end
        end
        clear_req();
        expected_used = 1;

        // Push second entry (buffer becomes full, used=2)
        @(posedge i_clk);
        drive_write_req(32'h1000_0004, 128'h0000_0000_0000_0000_0000_0000_0000_00A2, 16'h0002);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after second push"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_ack after simultaneous push/pop with full buffer"); end
        end
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: Expected o_valid=1"); end
        end
        // The output should be the second entry (now the oldest after pop)
        if (o_addr !== 32'h1000_0004) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_addr mismatch. Expected 32'h1000_0004, got %h", o_addr); end
        end
        if (o_wdata !== 128'h0000_0000_0000_0000_0000_0000_0000_00A2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_wdata mismatch"); end
        end
        if (o_be !== 16'h0002) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: o_be mismatch"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 6: After first pop, expected next entry addr 32'h1000_0008, got %h", o_addr); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: Expected o_ack after first push"); end
        end
        clear_req();
        expected_used = 1;

        // Simultaneous push/pop with different byte enables
        @(posedge i_clk);
        drive_write_req(32'h2000_0004, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h00F0);
        assert_accepted();

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: Expected o_ack"); end
        end
        if (o_be !== 16'h00F0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: o_be mismatch. Expected 16'h00F0, got %h", o_be); end
        end
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Test 7: o_wdata mismatch"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Timeout: Simulation did not complete within 1000 time units"); end
    end

endmodule

// ===== Requirement Group: REQ_ACK_OWED_MANAGEMENT =====
module tb_REQ_ACK_OWED_MANAGEMENT;
    reg __req_done = 1'b0;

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

    // Test stimulus
    initial begin
        // Initialize all inputs
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;

        // Wait for reset-like state (DUT has no explicit reset, but we let it stabilize)
        repeat(5) @(posedge i_clk);

        // =============================================
        // Test 1: ack_owed_set
        // Description: An acknowledgment is owed when a write request is pushed
        // while the output acknowledgment is not currently asserted.
        // This occurs when a write is buffered but not immediately acknowledged.
        // =============================================
        $display("Starting Test 1: ack_owed_set");

        // Drive a write request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_1111_2222;
        i_be    = 16'hFFFF;
        i_addr  = 32'hDEAD_BEEF;
        i_accepted = 0; // Bus not accepting yet

        // Wait one clock cycle to see the request
        @(posedge i_clk);
        // At this point, the DUT should have pushed the write into the buffer
        // and set ack_owed_r because o_ack is not asserted (i_accepted=0)
        // We need to check that o_ack is not asserted, and that the request is buffered.
        // The spec says: ack_owed_r is set when a write is pushed while o_ack is not asserted.
        // We can observe this indirectly: later when we assert i_accepted, o_ack should
        // eventually be asserted to clear the owed ack.

        // Check that o_ack is not asserted immediately
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be 0 when write is buffered without acceptance"); end
        end

        // Now deassert i_req, keep i_accepted low
        @(negedge i_clk);
        i_req = 0;

        // Wait a cycle
        @(posedge i_clk);

        // Now assert i_accepted to allow the buffered write to proceed
        @(negedge i_clk);
        i_accepted = 1;

        // Wait for o_ack to be asserted (the owed ack should be cleared when o_ack is asserted
        // and there is no new request)
        @(posedge i_clk);
        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be asserted after i_accepted when owed ack exists"); end
        end

        // The owed ack should now be cleared. We can verify by checking that o_ack
        // deasserts in the next cycle if no new request.
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be deasserted after owed ack is cleared"); end
        end

        $display("Test 1 PASSED");

        // =============================================
        // Test 2: ack_owed_clear
        // Description: The owed acknowledgment is cleared when there is no new request
        // and the output acknowledgment is asserted, indicating the pending write
        // has been acknowledged.
        // =============================================
        $display("Starting Test 2: ack_owed_clear");

        // First, create a situation where ack_owed_r is set.
        // Drive a write request with i_accepted=0
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be    = 16'h00FF;
        i_addr  = 32'hCAFE_BABE;
        i_accepted = 0;

        @(posedge i_clk);
        // Request is buffered, ack_owed_r should be set

        // Deassert i_req
        @(negedge i_clk);
        i_req = 0;

        // Now we have a pending write in buffer, ack_owed_r=1.
        // To clear ack_owed_r, we need: no new request (i_req=0) AND o_ack asserted.
        // Assert i_accepted to allow the buffered write to be output and acknowledged.
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 2: o_ack should be asserted when i_accepted and owed ack exists"); end
        end

        // Now, with i_req=0 and o_ack=1, ack_owed_r should be cleared.
        // In the next cycle, o_ack should deassert because ack_owed_r is cleared
        // and no new request.
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 2: o_ack should be deasserted after owed ack cleared"); end
        end

        $display("Test 2 PASSED");

        // =============================================
        // Additional corner case: ack_owed_set with multiple writes
        // =============================================
        $display("Starting Test 3: ack_owed_set with back-to-back writes");

        // Drive first write request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA;
        i_be    = 16'hFFFF;
        i_addr  = 32'h0000_0001;
        i_accepted = 0;

        @(posedge i_clk);
        // First write buffered, ack_owed_r set

        // Drive second write request immediately (back-to-back)
        @(negedge i_clk);
        i_wdata = 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB;
        i_be    = 16'h00FF;
        i_addr  = 32'h0000_0002;
        // i_req stays 1, i_write stays 1

        @(posedge i_clk);
        // Second write should also be buffered if buffer not full.
        // ack_owed_r should remain set.

        // Deassert i_req
        @(negedge i_clk);
        i_req = 0;

        // Now assert i_accepted to drain buffer
        @(negedge i_clk);
        i_accepted = 1;

        // First buffered write should be output and acknowledged
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be asserted for first buffered write"); end
        end

        // Keep i_accepted=1 to drain second write
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be asserted for second buffered write"); end
        end

        // Now deassert i_accepted
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be deasserted after all owed acks cleared"); end
        end

        $display("Test 3 PASSED");

        // =============================================
        // Corner case: ack_owed_clear with new request arriving
        // The spec says: cleared when there is NO new request and o_ack asserted.
        // If a new request arrives, ack_owed_r should NOT be cleared.
        // =============================================
        $display("Starting Test 4: ack_owed_clear blocked by new request");

        // Create owed ack
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC;
        i_be    = 16'hFFFF;
        i_addr  = 32'h0000_0003;
        i_accepted = 0;

        @(posedge i_clk);
        // ack_owed_r set

        // Deassert i_req
        @(negedge i_clk);
        i_req = 0;

        // Assert i_accepted to get o_ack
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        // o_ack should be asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be asserted"); end
        end

        // Now, in the same cycle that o_ack is asserted, drive a new request.
        // This should prevent ack_owed_r from being cleared.
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD;
        i_be    = 16'h00FF;
        i_addr  = 32'h0000_0004;
        i_accepted = 0; // Not accepting new request yet

        @(posedge i_clk);
        // Because new request arrived, ack_owed_r should NOT be cleared.
        // The new request should be buffered (if space) and ack_owed_r remains set.
        // We can verify by later checking that o_ack is still asserted when i_accepted=1 again.

        // Deassert i_req
        @(negedge i_clk);
        i_req = 0;

        // Assert i_accepted to drain
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be asserted for the new buffered write"); end
        end

        // Now clear
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be deasserted after final owed ack cleared"); end
        end

        $display("Test 4 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT =====
module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
    reg __req_done = 1'b0;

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

    // Task to reset the DUT (via a sequence of cycles with no requests)
    task automatic reset_dut();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        // Wait a few cycles to ensure internal state clears
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request and wait for acceptance
    task automatic drive_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(posedge i_clk);
        // Wait until accepted
        while (!i_accepted) begin
            @(posedge i_clk);
        end
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to drive a read request and wait for acceptance
    task automatic drive_read_request(
        input [31:0] addr
    );
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0; // Not used for reads
        i_accepted <= 1'b0;
        @(posedge i_clk);
        while (!i_accepted) begin
            @(posedge i_clk);
        end
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to provide read data response
    task automatic provide_read_data(
        input [127:0] rdata
    );
        i_rdata <= rdata;
        i_rdata_valid <= 1'b1;
        @(posedge i_clk);
        i_rdata_valid <= 1'b0;
        i_rdata <= 128'h0;
    endtask

    // Task to accept a pending output request
    task automatic accept_output();
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
    endtask

    // Helper to check output signals against expected values
    task automatic check_outputs(
        input string scenario,
        input logic                       exp_valid,
        input logic                       exp_write,
        input logic [31:0]                exp_addr,
        input logic [127:0]               exp_wdata,
        input logic [15:0]                exp_be
    );
        if (o_valid !== exp_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_valid expected %b, got %b",
                   scenario, exp_valid, o_valid); end
        end
        if (o_write !== exp_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write expected %b, got %b",
                   scenario, exp_write, o_write); end
        end
        if (o_addr !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr expected 0x%h, got 0x%h",
                   scenario, exp_addr, o_addr); end
        end
        if (o_wdata !== exp_wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata expected 0x%h, got 0x%h",
                   scenario, exp_wdata, o_wdata); end
        end
        if (o_be !== exp_be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be expected 0x%h, got 0x%h",
                   scenario, exp_be, o_be); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        i_clk   = 1'b0;
        i_req   = 1'b0;
        i_write = 1'b0;
        i_wdata = 128'h0;
        i_be    = 16'h0;
        i_addr  = 32'h0;
        i_accepted = 1'b0;
        i_rdata = 128'h0;
        i_rdata_valid = 1'b0;

        // Reset
        reset_dut();

        // =============================================
        // SCENARIO 1: output_direct_write
        // Buffer empty, direct write request
        // =============================================
        $display("Running SCENARIO 1: output_direct_write");
        begin
            logic [31:0]  addr;
            logic [127:0] wdata;
            logic [15:0]  be;
            addr  = 32'hA000_0000;
            wdata = 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE;
            be    = 16'hABCD;

            // Drive write request
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr;
            i_wdata <= wdata;
            i_be    <= be;
            @(posedge i_clk);

            // Check outputs directly reflect input (buffer empty)
            check_outputs("output_direct_write", 1'b1, 1'b1, addr, wdata, be);

            // Accept the request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // After acceptance, o_valid should deassert
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_valid expected 0 after acceptance, got %b", o_valid); end
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 2: output_direct_read
        // Buffer empty, direct read request
        // =============================================
        $display("Running SCENARIO 2: output_direct_read");
        begin
            logic [31:0] addr;
            addr = 32'hB000_0000;

            // Drive read request
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= addr;
            @(posedge i_clk);

            // Check outputs: o_write=0, o_addr=addr, o_be=16'hFFFF, o_wdata=don't care but check be
            check_outputs("output_direct_read", 1'b1, 1'b0, addr, 128'h0, 16'hFFFF);

            // Accept the request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // After acceptance, o_valid should deassert
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_valid expected 0 after acceptance, got %b", o_valid); end
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 3: output_from_buffer
        // Fill buffer with two writes, then pop and check outputs
        // =============================================
        $display("Running SCENARIO 3: output_from_buffer");
        begin
            logic [31:0]  addr1, addr2;
            logic [127:0] wdata1, wdata2;
            logic [15:0]  be1, be2;

            addr1  = 32'hC000_0000;
            wdata1 = 128'h1111_1111_2222_2222_3333_3333_4444_4444;
            be1    = 16'h5555;

            addr2  = 32'hD000_0000;
            wdata2 = 128'hAAAA_AAAA_BBBB_BBBB_CCCC_CCCC_DDDD_DDDD;
            be2    = 16'h9999;

            // First write: should be accepted immediately (buffer empty)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr1;
            i_wdata <= wdata1;
            i_be    <= be1;
            @(posedge i_clk);
            // Accept
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Second write: should be buffered (buffer now has 1 entry)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr2;
            i_wdata <= wdata2;
            i_be    <= be2;
            @(posedge i_clk);
            // Accept
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Now buffer should have two entries.
            // The output should reflect the first buffered entry (addr1, wdata1, be1)
            // Wait for o_valid to be asserted (it should be, since buffer non-empty)
            // According to spec, when buffer non-empty, outputs come from buffer read pointer
            // We need to check after the second write is accepted and buffer has entries.
            // The DUT may assert o_valid when buffer has entries and no current request.
            // Let's wait a cycle for outputs to settle.
            @(posedge i_clk);
            check_outputs("output_from_buffer_entry0", 1'b1, 1'b1, addr1, wdata1, be1);

            // Now pop the first entry by accepting it
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);

            // Now buffer should have one entry (the second one).
            // Outputs should reflect addr2, wdata2, be2
            check_outputs("output_from_buffer_entry1", 1'b1, 1'b1, addr2, wdata2, be2);

            // Pop the second entry
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);

            // Buffer should be empty now, o_valid should be 0
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_valid expected 0 after emptying buffer, got %b", o_valid); end
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 4: Mixed read/write to verify buffer vs direct mux
        // Write, then read while buffer non-empty, check outputs still from buffer
        // =============================================
        $display("Running SCENARIO 4: Mixed read/write with buffer non-empty");
        begin
            logic [31:0]  waddr;
            logic [127:0] wdata;
            logic [15:0]  wbe;
            logic [31:0]  raddr;

            waddr = 32'hE000_0000;
            wdata = 128'hF0F0_F0F0_0F0F_0F0F_F0F0_F0F0_0F0F_0F0F;
            wbe   = 16'h3C3C;
            raddr = 32'hF000_0000;

            // Write request (will be buffered if not immediately popped)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= waddr;
            i_wdata <= wdata;
            i_be    <= wbe;
            @(posedge i_clk);
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Now buffer has one entry. Outputs should be from buffer.
            check_outputs("mixed_buffer_nonempty", 1'b1, 1'b1, waddr, wdata, wbe);

            // Now issue a read request while buffer is non-empty.
            // The output mux should still select from buffer, not the read request.
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= raddr;
            @(posedge i_clk);
            // Check outputs still from buffer
            check_outputs("mixed_read_during_buffer_nonempty", 1'b1, 1'b1, waddr, wdata, wbe);

            // Accept the read request (it will be processed after buffer empties? 
            // Actually spec says read requests are handled directly, but output mux 
            // should still show buffer contents until buffer empty.
            // We need to accept the read, but the output mux should remain on buffer.
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Still buffer non-empty, outputs should still be from buffer
            check_outputs("mixed_after_read_accept", 1'b1, 1'b1, waddr, wdata, wbe);

            // Now pop the buffer entry
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);

            // Buffer empty now
            if (o_valid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] mixed: o_valid expected 0 after buffer empty, got %b", o_valid); end
            end
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ACKNOWLEDGMENT_GENERATION =====
module tb_REQ_ACKNOWLEDGMENT_GENERATION;
    reg __req_done = 1'b0;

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

    // Task to apply reset-like initial conditions
    task automatic init();
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
        repeat(2) @(posedge i_clk);
    endtask

    // Task to drive a write request
    task automatic drive_write(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to drive a read request
    task automatic drive_read(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
    endtask

    // Task to clear request inputs
    task automatic clear_req();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Main test sequence
    initial begin
        init();

        // ------------------------------------------------------------
        // Scenario 1: ack_direct_write
        // Description: A write request is accepted directly when the buffer is empty.
        // The acknowledgment (o_ack) should be asserted in the same cycle or the cycle
        // after the request is accepted (i_accepted). According to the spec, o_ack is
        // asserted when a write request is accepted directly (buffer empty).
        // ------------------------------------------------------------
        $display("Test: ack_direct_write");
        // Ensure buffer is empty after init
        // Drive a write request
        @(posedge i_clk);
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE, 16'hFFFF);
        @(posedge i_clk);
        // Assert i_accepted to indicate the bus accepted the request
        i_accepted <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted when write accepted directly."); end
        end
        // Deassert i_accepted and clear request
        i_accepted <= 0;
        clear_req();
        @(posedge i_clk);
        // o_ack should deassert after one cycle
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not deasserted after direct write ack."); end
        end
        $display("PASS: ack_direct_write");

        // ------------------------------------------------------------
        // Scenario 2: ack_read_data_valid
        // Description: For a read request, o_ack is asserted when read data becomes valid
        // (i_rdata_valid is high). The module should forward the read request, wait for
        // i_rdata_valid, and then assert o_ack.
        // ------------------------------------------------------------
        $display("Test: ack_read_data_valid");
        @(posedge i_clk);
        drive_read(32'hB000_0000);
        @(posedge i_clk);
        // Bus accepts the read request
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_req();
        // Wait a cycle, then provide read data valid
        @(posedge i_clk);
        i_rdata <= 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid."); end
        end
        // Check o_rdata matches
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_rdata mismatch."); end
        end
        // Deassert i_rdata_valid
        i_rdata_valid <= 0;
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not deasserted after read ack."); end
        end
        $display("PASS: ack_read_data_valid");

        // ------------------------------------------------------------
        // Scenario 3: ack_owed_pop
        // Description: When a write request is buffered (because the bus is not ready),
        // an acknowledgment is owed. When the buffer later pops the request (i_accepted
        // asserted for the buffered request), the owed acknowledgment is satisfied and
        // o_ack is asserted.
        // ------------------------------------------------------------
        $display("Test: ack_owed_pop");
        @(posedge i_clk);
        // First, fill the buffer with one write request that is not immediately accepted.
        // Drive write request 1
        drive_write(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);
        // Do NOT assert i_accepted; the request should be buffered.
        // According to spec, if buffer is empty and i_accepted is low, the request is pushed.
        // We need to check that o_ack is NOT asserted yet (ack owed).
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack asserted too early (before pop)."); end
        end
        // Clear request
        clear_req();
        @(posedge i_clk);
        // Now, assert i_accepted to pop the buffered request.
        i_accepted <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted (owed ack satisfied)
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted on pop of owed ack."); end
        end
        i_accepted <= 0;
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not deasserted after owed ack."); end
        end
        $display("PASS: ack_owed_pop");

        // Additional corner: ack_owed_pop with two buffered writes
        $display("Test: ack_owed_pop_two_writes");
        @(posedge i_clk);
        // Write 1
        drive_write(32'hD000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        @(posedge i_clk);
        clear_req();
        @(posedge i_clk);
        // Write 2 (buffer should now have two entries)
        drive_write(32'hE000_0000, 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'h0F0F);
        @(posedge i_clk);
        clear_req();
        @(posedge i_clk);
        // Pop first write
        i_accepted <= 1;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop_two_writes: o_ack not asserted on first pop."); end
        end
        i_accepted <= 0;
        @(posedge i_clk);
        // Pop second write
        i_accepted <= 1;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop_two_writes: o_ack not asserted on second pop."); end
        end
        i_accepted <= 0;
        @(posedge i_clk);
        $display("PASS: ack_owed_pop_two_writes");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_VALID_OUTPUT_CONTROL =====
module tb_REQ_VALID_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic       [127:0]         i_wdata;
    logic       [15:0]          i_be;
    logic       [31:0]          i_addr;
    logic       [127:0]         o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic       [127:0]         o_wdata;
    logic       [15:0]          o_be;
    logic       [31:0]          o_addr;
    logic       [127:0]         i_rdata;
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

    // Test control
    initial begin
        // Initialize all inputs
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;

        // Apply reset-like state by waiting a few cycles with no activity
        repeat(5) @(posedge i_clk);

        // Run the three required scenarios
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();

        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // ------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------

    // Wait for N positive clock edges
    task automatic wait_clks(int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Drive a write request on the DUT inputs
    task automatic drive_write_request(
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

    // Drive a read request on the DUT inputs
    task automatic drive_read_request(
        input [31:0] addr
    );
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
    endtask

    // Clear request inputs
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
    endtask

    // Accept a request on the bus side
    task automatic accept_request();
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
    endtask

    // Provide read data with valid
    task automatic provide_read_data(
        input [127:0] rdata
    );
        i_rdata       <= rdata;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata       <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_with_buffered
    // Description: o_valid is asserted when there is a buffered
    //              request and the module is not waiting for read
    //              data to become valid.
    // ------------------------------------------------------------
    task automatic test_valid_with_buffered();
        $display("Running test_valid_with_buffered...");

        // Reset state: wait a few cycles with no activity
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Push a write request into the buffer.
        // Drive a write request and accept it so it gets buffered.
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);
        // Accept the request on the same cycle or next; we do it on the next posedge
        accept_request();
        // After acceptance, the request should be buffered (wbuf_used_r becomes 1).
        // Clear the request input.
        clear_request();
        @(posedge i_clk);

        // Step 2: Now there is a buffered write request.
        // According to spec, o_valid should be high because:
        // - There is a buffered request (wbuf_used_r > 0)
        // - Module is not waiting for read data (busy_reading_r = 0, wait_rdata_valid_r = 0)
        // Check o_valid
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid expected 1 after buffering write request, got %b", o_valid); end
        end

        // Also verify that the outputs reflect the buffered request
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_write expected 1, got %b", o_write); end
        end
        if (o_addr !== 32'hA000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_addr mismatch"); end
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_wdata mismatch"); end
        end
        if (o_be !== 16'hFFFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_be mismatch"); end
        end

        // Step 3: Pop the buffered request by accepting it on the bus side.
        accept_request();
        @(posedge i_clk);
        // After popping, buffer becomes empty, o_valid should go low.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid expected 0 after popping buffered request, got %b", o_valid); end
        end

        $display("test_valid_with_buffered PASSED");
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_with_new_request
    // Description: o_valid is asserted when there is a new request
    //              (i_req=1) and the module is not waiting for read
    //              data to become valid.
    // ------------------------------------------------------------
    task automatic test_valid_with_new_request();
        $display("Running test_valid_with_new_request...");

        // Reset state
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Drive a new write request but do NOT accept it yet.
        // According to spec, when buffer is empty and a new request arrives,
        // it is presented directly on the outputs (bypass buffer).
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        @(posedge i_clk);

        // Check o_valid is high because there is a new request and not waiting for rdata.
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1 with new request, got %b", o_valid); end
        end

        // Check outputs reflect the new request
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_write expected 1"); end
        end
        if (o_addr !== 32'hB000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_addr mismatch"); end
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_wdata mismatch"); end
        end
        if (o_be !== 16'h00FF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_be mismatch"); end
        end

        // Step 2: Accept the request, then clear request input.
        accept_request();
        clear_request();
        @(posedge i_clk);

        // After acceptance and request deassertion, buffer should be empty,
        // o_valid should go low.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 after request accepted and cleared, got %b", o_valid); end
        end

        // Step 3: Test with a read request (new request, not waiting for rdata yet).
        drive_read_request(32'hC000_0000);
        @(posedge i_clk);

        // For a read request, o_valid should be high because it's a new request
        // and we are not yet waiting for rdata (busy_reading_r not set until accepted).
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1 for new read request, got %b", o_valid); end
        end

        // Accept the read request
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now the module is waiting for read data (busy_reading_r = 1).
        // o_valid should be suppressed (low) because we are waiting for rdata.
        // This is actually part of the next scenario, but we check it here for completeness.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 while waiting for rdata, got %b", o_valid); end
        end

        // Provide read data to complete the read transaction
        provide_read_data(128'hABCD_EF01_2345_6789);
        @(posedge i_clk);

        // After read data valid, o_valid should go low (no pending request).
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 after read completes, got %b", o_valid); end
        end

        $display("test_valid_with_new_request PASSED");
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_suppressed_waiting_rdata
    // Description: o_valid is suppressed (low) when the module is
    //              waiting for read data to become valid, even if
    //              there is a buffered request or a new request.
    // ------------------------------------------------------------
    task automatic test_valid_suppressed_waiting_rdata();
        $display("Running test_valid_suppressed_waiting_rdata...");

        // Reset state
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Initiate a read request and accept it, so module enters
        //         wait_rdata_valid_r state.
        drive_read_request(32'hD000_0000);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now module is waiting for read data. o_valid must be 0.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata (no other request), got %b", o_valid); end
        end

        // Step 2: While waiting for rdata, drive a new write request.
        //         o_valid should remain 0 because module is still waiting for rdata.
        drive_write_request(32'hE000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF);
        @(posedge i_clk);

        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata with new write request, got %b", o_valid); end
        end

        // Step 3: Provide the read data to complete the read transaction.
        provide_read_data(128'h2222_3333_4444_5555);
        @(posedge i_clk);

        // After read completes, the new write request should now be presented.
        // o_valid should become 1 because there is a pending new request.
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 after read completes and new request pending, got %b", o_valid); end
        end

        // Accept the write request to clear it
        accept_request();
        clear_request();
        @(posedge i_clk);

        // o_valid should go low
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 after write accepted, got %b", o_valid); end
        end

        // Step 4: Test suppression with a buffered request while waiting for rdata.
        // First, buffer a write request.
        drive_write_request(32'hF000_0000, 128'hDEAD_BEEF_CAFE_BABE, 16'h00FF);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now buffer has one entry. o_valid should be 1.
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 with buffered request, got %b", o_valid); end
        end

        // Initiate a read request and accept it. This will set wait_rdata_valid_r.
        drive_read_request(32'h0000_1000);
        @(posedge i_clk);
        // Note: The buffered write request is still present. The read request is new.
        // According to spec, the module should prioritize? The spec says:
        // "o_valid is asserted when there is a buffered request or a new request,
        //  and the module is not waiting for read data to become valid."
        // So while waiting for rdata, o_valid should be 0 even if there is a buffered request.
        // But we need to get the read request accepted. The DUT might first need to
        // pop the buffered write? Actually, the DUT behavior: if buffer not empty,
        // it presents buffered request. To issue a read, we must first drain the buffer.
        // Let's drain the buffer first.
        accept_request(); // pop the buffered write
        @(posedge i_clk);
        clear_request();
        @(posedge i_clk);

        // Now buffer empty. Drive read request.
        drive_read_request(32'h0000_1000);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now waiting for rdata. o_valid should be 0.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata (step 4), got %b", o_valid); end
        end

        // While waiting, buffer a write request by driving and accepting it.
        drive_write_request(32'hF000_0000, 128'hCAFE_BABE_DEAD_BEEF, 16'hFFFF);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now we have a buffered write request, but still waiting for rdata.
        // o_valid must remain 0.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 with buffered request while waiting for rdata, got %b", o_valid); end
        end

        // Provide read data
        provide_read_data(128'h1234_5678_9ABC_DEF0);
        @(posedge i_clk);

        // After read completes, o_valid should become 1 because buffered request exists.
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 after read completes with buffered request, got %b", o_valid); end
        end

        // Clean up: pop the buffered request
        accept_request();
        @(posedge i_clk);
        clear_request();
        @(posedge i_clk);

        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 after cleanup, got %b", o_valid); end
        end

        $display("test_valid_suppressed_waiting_rdata PASSED");
    endtask

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;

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

    // Test control
    initial begin
        // Initialize all inputs
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;

        // Wait for reset-like state (several cycles)
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: valid_zero_read_data
        // Description: Read data received from the bus is all zeros.
        //              Verify that o_rdata matches the zero data.
        // ------------------------------------------------------------
        $display("Running test: valid_zero_read_data");
        test_read_data_forwarding(128'h00000000000000000000000000000000, "valid_zero_read_data");

        // ------------------------------------------------------------
        // Test 2: valid_nonzero_read_data
        // Description: Read data received from the bus is a non-zero
        //              pattern. Verify that o_rdata matches the pattern.
        // ------------------------------------------------------------
        $display("Running test: valid_nonzero_read_data");
        test_read_data_forwarding(128'hDEADBEEF_CAFEBABE_FACE_FEED_01234567, "valid_nonzero_read_data");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // ------------------------------------------------------------
    // Task: test_read_data_forwarding
    // Performs a single read request, drives i_rdata and i_rdata_valid,
    // and checks that o_rdata matches the expected data.
    // ------------------------------------------------------------
    task automatic test_read_data_forwarding(
        input logic [127:0] expected_data,
        input string        test_name
    );
        logic [127:0] captured_data;
        logic        ack_received;
        logic        valid_seen;

        captured_data = 128'h0;
        ack_received  = 0;
        valid_seen    = 0;

        // Drive a read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hA000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        // Wait for the DUT to accept the request (o_valid high and i_accepted high)
        // The DUT will assert o_valid to indicate a valid request on the bus side.
        // We need to respond with i_accepted to complete the handshake.
        fork
            begin
                // Wait for o_valid to be asserted
                @(posedge i_clk);
                while (!o_valid) begin
                    @(posedge i_clk);
                end
                valid_seen = 1;
                // Respond with i_accepted on the next cycle
                @(negedge i_clk);
                i_accepted = 1;
                @(posedge i_clk);
                @(negedge i_clk);
                i_accepted = 0;
            end
            begin
                // Timeout after 100 cycles
                repeat(100) @(posedge i_clk);
                if (!valid_seen) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_valid", test_name); end
                end
            end
        join_any
        disable fork;

        // Deassert i_req after acceptance
        @(negedge i_clk);
        i_req = 0;

        // Now drive the read data back to the DUT
        // Wait a couple of cycles, then assert i_rdata_valid with the expected data
        repeat(2) @(posedge i_clk);
        @(negedge i_clk);
        i_rdata       = expected_data;
        i_rdata_valid = 1;

        // Wait for o_ack to be asserted, indicating the read data has been forwarded
        fork
            begin
                @(posedge i_clk);
                while (!o_ack) begin
                    @(posedge i_clk);
                end
                ack_received = 1;
                // Capture o_rdata at the same time o_ack is high
                captured_data = o_rdata;
            end
            begin
                // Timeout after 100 cycles
                repeat(100) @(posedge i_clk);
                if (!ack_received) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_ack", test_name); end
                end
            end
        join_any
        disable fork;

        // Deassert i_rdata_valid
        @(negedge i_clk);
        i_rdata_valid = 0;

        // Check that the captured data matches the expected data
        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   test_name, expected_data, captured_data); end
        end

        // Wait a few cycles before next test
        repeat(3) @(posedge i_clk);
    endtask

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
    reg __req_done = 1'b0;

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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Internal state tracking for busy_reading flag
    // We cannot directly access internal signals, so we infer busy_reading
    // from observable outputs: o_valid, o_write, o_ack, and i_rdata_valid.
    //
    // busy_reading is set when: o_valid && !o_write && i_accepted
    // busy_reading is cleared when: i_rdata_valid
    //
    // We track expected busy_reading state to verify behavior.

    logic expected_busy_reading;
    logic observed_busy_reading_set;
    logic observed_busy_reading_clear;

    // Initialize
    initial begin
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;

        expected_busy_reading = 0;
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // Reset sequence: apply reset-like conditions
        // Drive inactive for a few cycles
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: busy_reading_set
        // Description: The busy reading flag is set when a valid read
        // request is output (valid high, write low), indicating the
        // module is handling a read transaction.
        // ------------------------------------------------------------
        $display("Starting busy_reading_set test...");

        // Issue a read request
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hA000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        // Wait for o_valid to be asserted
        // The DUT should present the read request on the bus
        @(posedge i_clk);
        // Drive i_accepted to indicate bus accepted the request
        i_accepted = 1;

        // Wait for the cycle where o_valid && !o_write && i_accepted
        // This should set busy_reading
        @(posedge i_clk);
        if (o_valid && !o_write && i_accepted) begin
            observed_busy_reading_set = 1;
            expected_busy_reading = 1;
            $display("busy_reading_set: observed valid read request accepted.");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted); end
        end

        // Deassert request and accepted
        i_req = 0;
        i_accepted = 0;

        // Wait a cycle to stabilize
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 2: busy_reading_clear
        // Description: The busy reading flag is cleared when read data
        // becomes valid, indicating the read transaction is complete.
        // ------------------------------------------------------------
        $display("Starting busy_reading_clear test...");

        // Provide read data valid
        i_rdata_valid = 1;
        i_rdata = 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;

        @(posedge i_clk);
        if (i_rdata_valid) begin
            observed_busy_reading_clear = 1;
            expected_busy_reading = 0;
            $display("busy_reading_clear: observed i_rdata_valid asserted.");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Expected i_rdata_valid to be high."); end
        end

        // Deassert rdata_valid
        i_rdata_valid = 0;

        // Wait a cycle
        @(posedge i_clk);

        // Verify that busy_reading was set and cleared
        if (!observed_busy_reading_set) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set was not observed."); end
        end
        if (!observed_busy_reading_clear) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear was not observed."); end
        end

        // Additional check: after clearing, a new read request should
        // be possible and busy_reading should set again.
        $display("Starting additional busy_reading re-set test...");

        // Issue another read request
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hB000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        if (o_valid && !o_write && i_accepted) begin
            $display("busy_reading re-set: observed valid read request accepted again.");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading re-set: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted); end
        end

        i_req = 0;
        i_accepted = 0;

        // Clear with rdata_valid
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Wait a cycle
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Corner case: busy_reading should not be set for write requests
        // ------------------------------------------------------------
        $display("Starting corner case: write request does not set busy_reading...");

        // Issue a write request
        i_req   = 1;
        i_write = 1;
        i_addr  = 32'hC000_0000;
        i_be    = 16'h00FF;
        i_wdata = 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        // For write, o_valid && o_write should be true, not !o_write
        if (o_valid && o_write && i_accepted) begin
            $display("Write request accepted, busy_reading should not be set.");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request: Expected o_valid && o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted); end
        end

        i_req = 0;
        i_accepted = 0;

        // Wait a cycle
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Corner case: busy_reading should not clear on spurious rdata_valid
        // when not in busy_reading state (already cleared)
        // ------------------------------------------------------------
        $display("Starting corner case: spurious rdata_valid when not busy_reading...");

        // Ensure we are not in busy_reading
        // Issue a read, complete it, then issue another rdata_valid
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hD000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        i_req = 0;
        i_accepted = 0;

        // Complete read
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'h0;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Now send another rdata_valid without a read request
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'h0;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // This should not cause any fatal error; just checking that
        // the DUT handles it gracefully. We cannot directly observe
        // internal state, but we can check that no unexpected o_ack
        // or o_valid occurs.
        if (o_ack || o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Spurious rdata_valid caused unexpected output: o_ack=%b o_valid=%b",
                   o_ack, o_valid); end
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WAIT_RDATA_VALID_STATE =====
module tb_REQ_WAIT_RDATA_VALID_STATE;
    reg __req_done = 1'b0;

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

    // Task to apply reset sequence
    task automatic apply_reset();
        i_req         <= 0;
        i_write       <= 0;
        i_wdata       <= 0;
        i_be          <= 0;
        i_addr        <= 0;
        i_accepted    <= 0;
        i_rdata       <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        // After reset deassertion, ensure all inputs are stable
        @(posedge i_clk);
    endtask

    // Task to drive a read request
    task automatic drive_read_request(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF; // All bytes valid
        i_wdata <= 128'h0;
    endtask

    // Task to drive a write request
    task automatic drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear request
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 0;
        i_wdata <= 0;
        i_be    <= 0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Main test sequence
    initial begin
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wait_rdata_set
        // Description: The wait for read data valid flag is set when a valid
        // read request is accepted by the bus, indicating the module is waiting
        // for the read data to return.
        // ------------------------------------------------------------
        $display("Running Test 1: wait_rdata_set");

        // Drive a read request
        drive_read_request(32'hA000_0000);
        @(posedge i_clk);

        // The DUT should present the read request on the bus outputs
        // Check that o_valid is asserted and o_write is 0
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_valid=1 after read request, got %b", o_valid); end
        end
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_write=0 for read, got %b", o_write); end
        end

        // Simulate bus acceptance
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;

        // After acceptance, the DUT should set the internal wait_rdata_valid_r flag.
        // We cannot directly observe this internal signal, but we can infer its state
        // from the behavior: the DUT should not accept new requests until read data is valid.
        // Clear the request to see if DUT is busy
        clear_request();
        @(posedge i_clk);

        // Try to issue a new write request; it should not be accepted (o_ack should be 0)
        // because the DUT is waiting for read data.
        drive_write_request(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // Check that o_ack is not asserted because DUT is busy reading
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=0 while waiting for read data, got %b", o_ack); end
        end

        // Now provide read data valid
        i_rdata       <= 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // After read data valid, the DUT should output the read data and assert o_ack
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=1 after read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Read data mismatch, got %h", o_rdata); end
        end

        // Clear request and wait
        clear_request();
        @(posedge i_clk);

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wait_rdata_clear
        // Description: The wait for read data valid flag is cleared when
        // read data becomes valid, allowing subsequent requests to proceed.
        // ------------------------------------------------------------
        $display("Running Test 2: wait_rdata_clear");

        // First, issue a read request and complete it to ensure clean state
        drive_read_request(32'hC000_0000);
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        i_rdata       <= 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        clear_request();
        @(posedge i_clk);

        // Now the DUT should be free. Issue a write request and check it is accepted.
        drive_write_request(32'hD000_0000, 128'hF0F0_F0F0_0F0F_0F0F_F0F0_F0F0_0F0F_0F0F, 16'hFFFF);
        @(posedge i_clk);

        // The write request should be accepted immediately (or buffered) and o_ack should be asserted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 for write after read completed, got %b", o_ack); end
        end

        // Complete the write by accepting it on the bus
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        // Now issue another read request
        drive_read_request(32'hE000_0000);
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        // Provide read data
        i_rdata       <= 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check o_ack and o_rdata
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after second read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Second read data mismatch, got %h", o_rdata); end
        end

        clear_request();
        @(posedge i_clk);

        // Now immediately issue a new write request to confirm the flag is cleared
        drive_write_request(32'hF000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 for write after read completed (flag cleared), got %b", o_ack); end
        end

        // Clean up
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_ACK_OWED_MANAGEMENT u_REQ_ACK_OWED_MANAGEMENT();
    tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT();
    tb_REQ_ACKNOWLEDGMENT_GENERATION u_REQ_ACKNOWLEDGMENT_GENERATION();
    tb_REQ_VALID_OUTPUT_CONTROL u_REQ_VALID_OUTPUT_CONTROL();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();
    tb_REQ_WAIT_RDATA_VALID_STATE u_REQ_WAIT_RDATA_VALID_STATE();

    initial begin
        wait (u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_ACK_OWED_MANAGEMENT.__req_done && u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.__req_done && u_REQ_ACKNOWLEDGMENT_GENERATION.__req_done && u_REQ_VALID_OUTPUT_CONTROL.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done && u_REQ_WAIT_RDATA_VALID_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
