module tb_REQ_ACK_OWED_MANAGEMENT;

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

    // Task to apply idle state (no request)
    task automatic idle_cycle();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to drive a write request
    task automatic drive_write(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
    endtask

    // Task to drive a read request
    task automatic drive_read(input [31:0] addr);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Task to accept one output from the DUT (assert i_accepted when o_valid=1)
    task automatic accept_output();
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] accept_output: Expected o_valid=1 to accept, got %b", o_valid);
        end
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to drain all pending outputs from the buffer
    task automatic drain_buffer();
        while (o_valid === 1'b1) begin
            i_accepted <= 1'b1;
            @(posedge i_clk);
        end
        i_accepted <= 1'b0;
        @(posedge i_clk);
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

        // Wait a few cycles to ensure DUT is in a known state
        wait_cycles(5);

        // =============================================
        // Test: ack_owed_set
        // Description: An acknowledgment is owed when a write request is pushed
        // while the output acknowledgment is not currently asserted.
        // This occurs when a write is buffered but not immediately acknowledged.
        //
        // Strategy:
        // 1. Drive first write into empty buffer. It is accepted and o_ack=1.
        // 2. Accept the output (i_accepted=1) to drain the first write from the
        //    output stage, freeing the buffer slot and allowing the next write
        //    to be presented.
        // 3. Drive second write while o_ack is low. The second write is buffered
        //    (push=1) but o_ack=0 because the output stage is now free but the
        //    DUT does not assert o_ack for a buffered write until the request
        //    is removed. This sets ack_owed_r.
        // 4. Remove request. DUT asserts o_ack to clear owed ack.
        // =============================================
        $display("Starting ack_owed_set test...");

        // Step 1: Drive first write into empty buffer.
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // After the first write is buffered, o_ack should be 1 (accepted by buffer).
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=1 after first write buffered, got %b", o_ack);
        end

        // Step 2: Remove the request and accept the output to drain the first write.
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        // o_ack should go low after the ack cycle.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 after first write ack cycle, got %b", o_ack);
        end

        // Accept the output to free the output stage.
        accept_output();

        // Step 3: Now drive a second write while o_ack is low. The buffer is empty
        // (we just drained it), so the write will be buffered. o_ack should be 0
        // because the DUT does not assert o_ack for a buffered write until the
        // request is removed. This sets ack_owed_r.
        drive_write(32'hA000_0004, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);

        // Check that o_ack is 0 when the second write is buffered.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 after buffering second write (ack_owed should be set), got %b", o_ack);
        end

        // Step 4: Remove the request. The DUT should now assert o_ack to clear
        // the owed acknowledgment (ack_owed_r).
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=1 to clear owed ack, got %b", o_ack);
        end

        // Step 5: After clearing, o_ack should go low again.
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 after clearing owed ack, got %b", o_ack);
        end

        $display("ack_owed_set test passed.");

        // Drain any remaining state.
        drain_buffer();

        // =============================================
        // Test: ack_owed_clear
        // Description: The owed acknowledgment is cleared when there is no new
        // request and the output acknowledgment is asserted, indicating the
        // pending write has been acknowledged.
        //
        // Strategy:
        // 1. Create a situation where ack_owed_r is set (same as ack_owed_set).
        // 2. Verify that when i_req=0 and o_ack is asserted, the owed ack is
        //    cleared and does not cause spurious assertions later.
        // 3. Verify that after clearing, a new write is acknowledged normally.
        // =============================================
        $display("Starting ack_owed_clear test...");

        // Buffer should be empty from drain_buffer() above.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_valid=0 after draining buffer, got %b", o_valid);
        end

        // Step 1: Drive first write to fill one buffer slot.
        drive_write(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 after first write, got %b", o_ack);
        end

        // Step 2: Remove request, wait for o_ack to go low, then accept output.
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after first ack cycle, got %b", o_ack);
        end

        // Accept the output to free the output stage.
        accept_output();

        // Step 3: Drive second write while o_ack is low. This sets ack_owed_r.
        drive_write(32'hB000_0004, 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'h0F0F);
        @(posedge i_clk);

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after buffering second write, got %b", o_ack);
        end

        // Step 4: Clear the request. The DUT should assert o_ack to clear ack_owed_r.
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 to clear owed ack, got %b", o_ack);
        end

        // Step 5: After clearing, o_ack should go low.
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after clearing, got %b", o_ack);
        end

        // Step 6: Verify that ack_owed_r is truly cleared by draining the buffer
        // and then driving a new write. The new write should be acknowledged
        // normally (o_ack=1 immediately).
        drain_buffer();

        drive_write(32'hB000_0008, 128'h0000_1111_2222_3333_4444_5555_6666_7777, 16'hFFFF);
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 for new write after clearing, got %b", o_ack);
        end

        // Remove request.
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        $display("ack_owed_clear test passed.");

        // Drain buffer for next test.
        drain_buffer();

        // =============================================
        // Additional corner case: ack_owed_set when buffer becomes full
        // and a third write arrives
        // =============================================
        $display("Starting ack_owed_set with buffer full test...");

        // Buffer should be empty.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_valid=0 at start, got %b", o_valid);
        end

        // Step 1: Fill buffer with two writes (buffer size is 2).
        // First write
        drive_write(32'hC000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=1 for first write, got %b", o_ack);
        end

        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        // Second write (buffer now has 2 entries, wbuf_used_r=2)
        drive_write(32'hC000_0004, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF);
        @(posedge i_clk);
        // When buffer has 1 entry and we push a second, o_ack may be 0 (ack_owed set)
        // or 1 depending on internal state. We just note the behavior.
        // The key is that after this, buffer is full.

        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        // If o_ack was 0 for the second write, we need to let the owed ack clear.
        // Wait until o_ack goes high then low, or just accept the output to drain.
        // Let's drain one entry by accepting it on the bus side.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_valid=1 when buffer has entries, got %b", o_valid);
        end

        // Accept one output to free a buffer slot.
        accept_output();

        // Now buffer has 1 entry. Drive a third write. This should be buffered
        // and may set ack_owed_r if o_ack is not asserted.
        drive_write(32'hC000_0008, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF);
        @(posedge i_clk);

        // Record whether o_ack was asserted.
        // If o_ack=0, then ack_owed_r should be set.
        // If o_ack=1, then it was acknowledged immediately (no owed ack).
        // Both are valid behaviors; we just verify consistency.
        if (o_ack === 1'b0) begin
            // ack_owed_r should be set. Clear request and check o_ack asserts.
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=1 to clear owed ack after third write, got %b", o_ack);
            end

            @(posedge i_clk);
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=0 after clearing, got %b", o_ack);
            end
        end else begin
            // o_ack was 1, so no owed ack. Just remove request.
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

        $display("ack_owed_set with buffer full test passed.");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        $finish;
    end

endmodule
