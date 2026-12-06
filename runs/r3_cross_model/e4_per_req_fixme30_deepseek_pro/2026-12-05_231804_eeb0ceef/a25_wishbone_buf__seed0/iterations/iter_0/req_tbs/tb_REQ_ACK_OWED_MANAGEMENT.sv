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

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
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
        // =============================================
        $display("Starting ack_owed_set test...");

        // Drive a write request. The buffer is empty, so it should be accepted.
        // o_ack should be asserted if the request is accepted immediately.
        // However, if the bus does not accept (i_accepted=0), the request is buffered,
        // and ack_owed_r should be set.
        // We will drive a write with i_accepted=0 to force buffering.
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // At this point, the write should be buffered (push=1, pop=0).
        // o_ack should be 0 because i_accepted was 0.
        // ack_owed_r should be set to 1.
        // We cannot directly observe ack_owed_r, but we can infer it from behavior:
        // When ack_owed_r is set, the DUT will assert o_ack on a subsequent cycle
        // when there is no new request (i_req=0) and the buffer is not empty.
        // Let's check that o_ack is not asserted immediately.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 after buffering write, got %b", o_ack);
        end

        // Now, remove the request and wait. The DUT should assert o_ack to clear the owed ack.
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        // Check that o_ack is asserted to clear the owed acknowledgment.
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=1 to clear owed ack, got %b", o_ack);
        end

        // After o_ack is asserted, ack_owed_r should be cleared.
        // Next cycle, o_ack should go low again (assuming no new request).
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 after clearing owed ack, got %b", o_ack);
        end

        $display("ack_owed_set test passed.");

        // =============================================
        // Test: ack_owed_clear
        // Description: The owed acknowledgment is cleared when there is no new
        // request and the output acknowledgment is asserted, indicating the
        // pending write has been acknowledged.
        // =============================================
        $display("Starting ack_owed_clear test...");

        // First, create a situation where ack_owed_r is set.
        // Drive a write with i_accepted=0 to buffer it.
        drive_write(32'hB000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);

        // Check o_ack is 0 (buffered, not accepted).
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after buffering write, got %b", o_ack);
        end

        // Now, we want to clear the owed ack. According to the spec:
        // "The owed acknowledgment is cleared when there is no new request and the
        // output acknowledgment is asserted, indicating the pending write has been acknowledged."
        // So we set i_req=0 and wait for o_ack to be asserted.
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);

        // o_ack should be asserted to clear the owed ack.
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 to clear owed ack, got %b", o_ack);
        end

        // After this cycle, ack_owed_r should be cleared.
        // To verify, we can drive another write and check that the behavior is correct
        // (i.e., no spurious o_ack from previous owed ack).
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after clearing, got %b", o_ack);
        end

        // Now drive a new write with i_accepted=1 to see if it gets acknowledged immediately.
        drive_write(32'hC000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        i_accepted <= 1'b1; // This time, accept it immediately.
        @(posedge i_clk);

        // Since i_accepted=1, the write should be accepted and o_ack should be asserted.
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 when accepted, got %b", o_ack);
        end

        // Remove request and check o_ack goes low.
        i_req <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=0 after accepted write, got %b", o_ack);
        end

        $display("ack_owed_clear test passed.");

        // =============================================
        // Additional corner case: ack_owed_set with buffer full
        // =============================================
        $display("Starting ack_owed_set with buffer full test...");

        // Fill the buffer with two writes (buffer size is 2).
        // First write
        drive_write(32'hD000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_0001, 16'hFFFF);
        @(posedge i_clk);
        // Second write (buffer should now be full)
        drive_write(32'hD000_0004, 128'h0000_0000_0000_0000_0000_0000_0000_0002, 16'hFFFF);
        @(posedge i_clk);

        // Now buffer is full (wbuf_used_r = 2). A third write should not be accepted,
        // and ack_owed_r should be set? Actually, the spec says:
        // "ack_owed_r: A flag indicating that an acknowledgment for a write request is owed.
        // This is used to ensure that write requests are properly acknowledged even if they are buffered."
        // When buffer is full, push=0, so no new request is buffered. ack_owed_r might not be set
        // because the request is not accepted. Let's check behavior.
        // Drive a third write with i_accepted=0.
        drive_write(32'hD000_0008, 128'h0000_0000_0000_0000_0000_0000_0000_0003, 16'hFFFF);
        @(posedge i_clk);

        // Since buffer is full, o_ack should be 0 (not accepted).
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=0 when buffer full, got %b", o_ack);
        end

        // Now, pop one entry by asserting i_accepted (but we need o_valid to be high for the bus to accept).
        // Actually, to pop, we need i_accepted=1 when o_valid=1.
        // Let's first check o_valid. It should be 1 because buffer is not empty.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_valid=1 when buffer not empty, got %b", o_valid);
        end

        // Accept the output request.
        i_accepted <= 1'b1;
        i_req <= 1'b0; // No new request
        @(posedge i_clk);

        // This should pop one entry. o_ack might be asserted if ack_owed_r was set?
        // Let's see. After popping, buffer has one entry. ack_owed_r might still be set from before?
        // We'll just check that the system is consistent.

        // Clear i_accepted.
        i_accepted <= 1'b0;
        @(posedge i_clk);

        // Now, we should be able to push the pending write.
        // But we already have i_req=1 from the third write? No, we set i_req=0.
        // Let's re-drive the third write.
        drive_write(32'hD000_0008, 128'h0000_0000_0000_0000_0000_0000_0000_0003, 16'hFFFF);
        @(posedge i_clk);

        // Now it should be buffered (buffer had one slot free).
        // Check o_ack. It might be 0 if not accepted, but ack_owed_r should be set.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=0 after buffering third write, got %b", o_ack);
        end

        // Clear request and wait for owed ack.
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] buffer_full: Expected o_ack=1 to clear owed ack, got %b", o_ack);
        end

        $display("ack_owed_set with buffer full test passed.");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        $finish;
    end

endmodule
