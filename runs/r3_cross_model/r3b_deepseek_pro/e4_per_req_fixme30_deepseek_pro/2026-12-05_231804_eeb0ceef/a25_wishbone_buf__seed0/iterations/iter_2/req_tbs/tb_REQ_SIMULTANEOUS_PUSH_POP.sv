`timescale 1ns / 1ps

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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset-like initial conditions
    // Drive all inputs to inactive state for many cycles to allow
    // internal state registers to settle to known values through
    // normal DUT operation (no explicit reset port exists).
    task automatic init_dut();
        i_clk   = 0;
        i_req   = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be    = 16'h0;
        i_addr  = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;
        // Wait many cycles to ensure any internal state machines
        // reach idle and X states are flushed.
        repeat(20) @(posedge i_clk);
    endtask

    // Task to drive a write request on the input interface.
    // Asserts i_req/i_write/i_addr/i_wdata/i_be at a negedge to avoid
    // races with posedge sampling, holds for one full cycle, then
    // deasserts at the next negedge.
    task automatic drive_write_req(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        @(negedge i_clk);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        @(negedge i_clk);
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to drive a read request on the input interface
    task automatic drive_read_req(
        input [31:0] addr
    );
        @(negedge i_clk);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        @(negedge i_clk);
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
    endtask

    // Task to apply bus acceptance (i_accepted) for one cycle
    task automatic apply_accepted();
        @(negedge i_clk);
        i_accepted <= 1;
        @(negedge i_clk);
        i_accepted <= 0;
    endtask

    // Task to provide read data valid with specified data
    task automatic provide_rdata(
        input [127:0] rdata
    );
        @(negedge i_clk);
        i_rdata       <= rdata;
        i_rdata_valid <= 1;
        @(negedge i_clk);
        i_rdata       <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // ------------------------------------------------------------
        // Test: Simultaneous push and pop for write requests
        // Description: When a push and pop occur simultaneously
        // (a new request is buffered while an existing buffered request
        // is forwarded and accepted), the buffer used count remains
        // unchanged since one entry is added and one is removed.
        // ------------------------------------------------------------

        // Step 1: Fill the buffer with one write request.
        // Drive a write request. It should be buffered (push).
        // We do not apply i_accepted yet, so the buffer should have 1 entry.
        drive_write_req(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD, 16'hFFFF);

        // After driving the request, wait one posedge for the DUT to register
        // the request and produce o_ack. The DUT samples i_req at posedge,
        // and o_ack should appear in the following cycle.
        @(posedge i_clk);
        // Check that o_ack is asserted (request accepted into buffer)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_ack after first write request buffered");
        end
        // Check that o_valid is not asserted (buffer not yet outputting to bus)
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_valid=0 after first write buffered");
        end

        // Step 2: Now we want to create a simultaneous push and pop.
        // The buffer currently has 1 entry (the first write).
        // We will drive a second write request (push) while simultaneously
        // applying i_accepted to pop the first entry.
        // This should result in the buffer used count remaining at 1.

        // Set up the second write request and i_accepted at negedge to avoid races.
        @(negedge i_clk);
        i_req      <= 1;
        i_write    <= 1;
        i_addr     <= 32'hB000_0000;
        i_wdata    <= 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be       <= 16'h00FF;
        i_accepted <= 1;  // This will pop the first entry

        // Deassert at next negedge
        @(negedge i_clk);
        i_req      <= 0;
        i_write    <= 0;
        i_addr     <= 32'h0;
        i_wdata    <= 128'h0;
        i_be       <= 16'h0;
        i_accepted <= 0;

        // After this cycle, the DUT should have processed both push and pop.
        // Check outputs at the next posedge.
        @(posedge i_clk);
        // o_ack should be asserted because the second write was buffered (push succeeded)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_ack after simultaneous push/pop (second write buffered)");
        end
        // o_valid should be asserted because the first entry is being output (pop)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_valid=1 during simultaneous push/pop (first entry popped)");
        end
        // Check that the output data corresponds to the first write request
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for popped first entry");
        end
        if (o_addr !== 32'hA000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for popped first entry");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for popped first entry");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write should be 1 for popped write entry");
        end

        // Step 3: Verify that the buffer still has one entry (the second write).
        // Apply i_accepted again to pop the second entry.
        apply_accepted();
        @(posedge i_clk);
        // o_valid should be asserted for the second entry
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_valid=1 when popping second entry");
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for second entry");
        end
        if (o_addr !== 32'hB000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for second entry");
        end
        if (o_be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for second entry");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write should be 1 for second entry");
        end
        // o_ack should not be asserted here (no new request)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_ack should be 0 after popping second entry with no new request");
        end

        // After this pop, buffer should be empty.
        // Verify by checking o_valid goes low.
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Expected o_valid=0 after buffer becomes empty");
        end

        // ------------------------------------------------------------
        // Additional scenario: Verify buffer count remains unchanged
        // during simultaneous push/pop by checking that after the
        // simultaneous operation, exactly one more pop is needed to
        // empty the buffer (which we already verified above).
        // ------------------------------------------------------------

        // All checks passed
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end

endmodule
