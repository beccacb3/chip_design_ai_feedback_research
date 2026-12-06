module tb_REQ_ACKNOWLEDGMENT_GENERATION;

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

    // Task to drive a write request (non-blocking)
    task automatic drive_write(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to drive a read request (non-blocking)
    task automatic drive_read(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
    endtask

    // Task to clear request inputs (non-blocking)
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
        // The acknowledgment (o_ack) should be asserted when the bus accepts the
        // request (i_accepted) while the request is still active.
        // According to the spec, o_ack is asserted when a write request is accepted
        // directly (buffer empty). The DUT samples i_accepted concurrently with the
        // request, so we drive them together.
        // ------------------------------------------------------------
        $display("Test: ack_direct_write");
        @(posedge i_clk);
        // Drive write request and assert i_accepted simultaneously
        i_req      <= 1;
        i_write    <= 1;
        i_addr     <= 32'hA000_0000;
        i_wdata    <= 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE;
        i_be       <= 16'hFFFF;
        i_accepted <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted in the cycle after acceptance
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted when write accepted directly.");
        end
        // Deassert i_accepted and clear request
        i_accepted <= 0;
        clear_req();
        @(posedge i_clk);
        // o_ack should deassert after one cycle
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not deasserted after direct write ack.");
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
        // Drive read request and assert i_accepted simultaneously
        i_req      <= 1;
        i_write    <= 0;
        i_addr     <= 32'hB000_0000;
        i_accepted <= 1;
        @(posedge i_clk);
        // Deassert i_accepted and clear request
        i_accepted <= 0;
        clear_req();
        // Wait a cycle, then provide read data valid
        @(posedge i_clk);
        i_rdata       <= 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid.");
        end
        // Check o_rdata matches
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_rdata mismatch.");
        end
        // Deassert i_rdata_valid
        i_rdata_valid <= 0;
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not deasserted after read ack.");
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
        // Drive write request WITHOUT i_accepted, so it gets buffered
        drive_write(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);
        // o_ack should NOT be asserted yet (ack owed, buffer not empty, no pop)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack asserted too early (before pop).");
        end
        // Clear request
        clear_req();
        @(posedge i_clk);
        // Now, assert i_accepted to pop the buffered request.
        i_accepted <= 1;
        @(posedge i_clk);
        // Check o_ack is asserted (owed ack satisfied)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted on pop of owed ack.");
        end
        i_accepted <= 0;
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not deasserted after owed ack.");
        end
        $display("PASS: ack_owed_pop");

        // Additional corner: ack_owed_pop with two buffered writes
        $display("Test: ack_owed_pop_two_writes");
        @(posedge i_clk);
        // Write 1 (buffered, no i_accepted)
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
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop_two_writes: o_ack not asserted on first pop.");
        end
        i_accepted <= 0;
        @(posedge i_clk);
        // Pop second write
        i_accepted <= 1;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop_two_writes: o_ack not asserted on second pop.");
        end
        i_accepted <= 0;
        @(posedge i_clk);
        $display("PASS: ack_owed_pop_two_writes");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        $finish;
    end

endmodule
