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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be 0 when write is buffered without acceptance");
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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be asserted after i_accepted when owed ack exists");
        end

        // The owed ack should now be cleared. We can verify by checking that o_ack
        // deasserts in the next cycle if no new request.
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 1: o_ack should be deasserted after owed ack is cleared");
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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 2: o_ack should be asserted when i_accepted and owed ack exists");
        end

        // Now, with i_req=0 and o_ack=1, ack_owed_r should be cleared.
        // In the next cycle, o_ack should deassert because ack_owed_r is cleared
        // and no new request.
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 2: o_ack should be deasserted after owed ack cleared");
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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be asserted for first buffered write");
        end

        // Keep i_accepted=1 to drain second write
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be asserted for second buffered write");
        end

        // Now deassert i_accepted
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 3: o_ack should be deasserted after all owed acks cleared");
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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be asserted");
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
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be asserted for the new buffered write");
        end

        // Now clear
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test 4: o_ack should be deasserted after final owed ack cleared");
        end

        $display("Test 4 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        $finish;
    end

endmodule
