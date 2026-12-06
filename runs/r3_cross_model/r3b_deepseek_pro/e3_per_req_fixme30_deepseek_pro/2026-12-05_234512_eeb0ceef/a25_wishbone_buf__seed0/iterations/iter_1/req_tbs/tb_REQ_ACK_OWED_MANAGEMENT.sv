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

    // Task to apply reset-like idle state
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

    // Task to apply bus acceptance
    task automatic apply_accepted();
        i_accepted <= 1'b1;
    endtask

    // Task to provide read data valid
    task automatic apply_rdata_valid(input [127:0] rdata);
        i_rdata <= rdata;
        i_rdata_valid <= 1'b1;
    endtask

    // Task to clear all inputs except clock
    task automatic clear_inputs();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_req = 1'b0;
        i_write = 1'b0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 1'b0;
        i_rdata = 128'h0;
        i_rdata_valid = 1'b0;

        // Apply reset-like idle for a few cycles
        repeat(3) idle_cycle();

        // ------------------------------------------------------------
        // Test Scenario: ack_owed_set
        // Description: An acknowledgment is owed when a write request is pushed
        // while the output acknowledgment is not currently asserted.
        // This occurs when a write is buffered but not immediately acknowledged.
        //
        // Strategy: First fill the 2-entry buffer with writes that are not
        // accepted, so o_ack eventually deasserts. Then push a third write
        // while o_ack is low. This write cannot be acknowledged immediately,
        // so ack_owed_r must be set. We verify indirectly by later asserting
        // i_accepted and observing o_ack go high without a new request.
        // ------------------------------------------------------------
        $display("Starting ack_owed_set test");

        // Write 1: buffer entry 0, may get immediate o_ack (buffer empty)
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // Write 2: buffer entry 1, may also get immediate o_ack if buffer
        // still has space. We do not check o_ack here; we just fill the buffer.
        drive_write(32'hA000_0010, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        @(posedge i_clk);

        // Now the buffer should be full (2 entries used).
        // Clear the request and wait for o_ack to deassert.
        // The DUT may still have o_ack high from the previous write.
        clear_inputs();
        @(posedge i_clk);

        // Wait until o_ack is low. The buffer is full, no new request,
        // and i_accepted is low, so o_ack should eventually go low.
        // We'll wait a few cycles for o_ack to settle.
        repeat(5) begin
            if (o_ack === 1'b0)
                break;
            @(posedge i_clk);
        end

        // Verify o_ack is low before we push the third write
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 0 before pushing write that triggers ack_owed");
        end

        // Write 3: buffer is full, o_ack is low. This write cannot be
        // acknowledged immediately, so ack_owed_r must be set.
        drive_write(32'hA000_0020, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);

        // Clear the request. The write is buffered (or pending), and
        // ack_owed_r should be set because o_ack was low when pushed.
        clear_inputs();
        @(posedge i_clk);

        // Now assert i_accepted. Since ack_owed_r is set and there is
        // no new request, o_ack should assert.
        apply_accepted();
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=1 when i_accepted is high and ack is owed");
        end

        // Clear acceptance
        i_accepted <= 1'b0;
        @(posedge i_clk);

        $display("ack_owed_set test passed");

        // ------------------------------------------------------------
        // Test Scenario: ack_owed_clear
        // Description: The owed acknowledgment is cleared when there is no new
        // request and the output acknowledgment is asserted, indicating the
        // pending write has been acknowledged.
        //
        // Strategy: Re-create the ack_owed condition, then assert i_accepted
        // to clear it. Verify that after clearing, another i_accepted without
        // a new request does not cause o_ack to assert.
        // ------------------------------------------------------------
        $display("Starting ack_owed_clear test");

        // First, drain the buffer by accepting the pending writes.
        // We have writes in the buffer; accept them one by one.
        // Apply i_accepted to pop the first buffered write.
        apply_accepted();
        @(posedge i_clk);
        i_accepted <= 1'b0;
        @(posedge i_clk);

        // Apply i_accepted again to pop the second buffered write.
        apply_accepted();
        @(posedge i_clk);
        i_accepted <= 1'b0;
        @(posedge i_clk);

        // Now the buffer should be empty. Wait for o_ack to go low.
        repeat(5) begin
            if (o_ack === 1'b0)
                break;
            @(posedge i_clk);
        end

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should be 0 after draining buffer");
        end

        // Now set up ack_owed_r again: push a write while o_ack is low
        // and buffer is empty (so it gets buffered without immediate ack).
        // Actually, with empty buffer, the DUT may assert o_ack immediately.
        // To force ack_owed, we need o_ack low when pushing.
        // Let's fill the buffer first without acceptance, then push a third.
        drive_write(32'hB000_0000, 128'hCCCC_DDDD_EEEE_FFFF_0000_1111_2222_3333, 16'hFFFF);
        @(posedge i_clk);

        drive_write(32'hB000_0010, 128'h4444_5555_6666_7777_8888_9999_AAAA_BBBB, 16'hFFFF);
        @(posedge i_clk);

        clear_inputs();
        @(posedge i_clk);

        // Wait for o_ack to go low
        repeat(5) begin
            if (o_ack === 1'b0)
                break;
            @(posedge i_clk);
        end

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should be 0 before third write");
        end

        // Push third write while o_ack is low -> ack_owed_r set
        drive_write(32'hB000_0020, 128'hDDDD_EEEE_FFFF_0000_1111_2222_3333_4444, 16'h00FF);
        @(posedge i_clk);

        clear_inputs();
        @(posedge i_clk);

        // Now apply i_accepted to assert o_ack and clear ack_owed_r
        apply_accepted();
        @(posedge i_clk);

        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 when i_accepted is high and ack is owed");
        end

        // Deassert i_accepted. ack_owed_r should now be cleared,
        // so o_ack should go low.
        i_accepted <= 1'b0;
        @(posedge i_clk);

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after ack owed is cleared and i_accepted deasserted");
        end

        // Verify that ack_owed_r is indeed cleared by driving another
        // i_accepted without a new request. o_ack should remain 0.
        apply_accepted();
        @(posedge i_clk);

        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: o_ack should remain 0 when no ack is owed");
        end

        i_accepted <= 1'b0;
        @(posedge i_clk);

        $display("ack_owed_clear test passed");

        // ------------------------------------------------------------
        // Additional corner: ack_owed should not be set if o_ack is already
        // asserted when the write is pushed. This can happen if a previous
        // ack is still being asserted.
        // ------------------------------------------------------------
        $display("Starting ack_owed_not_set_when_o_ack_high test");

        // Drain any remaining buffer contents first
        apply_accepted();
        @(posedge i_clk);
        i_accepted <= 1'b0;
        @(posedge i_clk);

        apply_accepted();
        @(posedge i_clk);
        i_accepted <= 1'b0;
        @(posedge i_clk);

        // Wait for o_ack to go low
        repeat(5) begin
            if (o_ack === 1'b0)
                break;
            @(posedge i_clk);
        end

        // Drive a write and accept it immediately so o_ack goes high
        drive_write(32'hC000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        apply_accepted();
        @(posedge i_clk);

        // Check o_ack is high
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_not_set: Expected o_ack=1 when write is accepted immediately");
        end

        // Now drive another write while o_ack is still high (keep i_accepted high).
        // This should not set ack_owed_r because o_ack is already asserted.
        drive_write(32'hC000_0004, 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'hFFFF);
        @(posedge i_clk);

        // Clear request and acceptance
        clear_inputs();
        @(posedge i_clk);

        // Now o_ack should be low because no ack is owed (the second write
        // was acknowledged immediately via o_ack being high when pushed).
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_not_set: Expected o_ack=0 after clearing, because no ack should be owed");
        end

        // Verify by asserting i_accepted: o_ack should stay 0
        apply_accepted();
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_not_set: o_ack should be 0 when no ack is owed");
        end

        i_accepted <= 1'b0;
        @(posedge i_clk);

        $display("ack_owed_not_set_when_o_ack_high test passed");

        // All tests passed
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        $finish;
    end

endmodule
