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
        // ------------------------------------------------------------
        $display("Starting ack_owed_set test");

        // Drive a write request without acceptance (so it gets buffered)
        // At this point o_ack should be 0, and the write should be buffered.
        // According to spec, ack_owed_r should be set.
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // Check that o_ack is not asserted (since not accepted)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Expected o_ack=0 when write is buffered without acceptance");
        end

        // Now clear the request, but keep i_accepted low.
        // The buffered write should remain, and ack_owed_r should be set.
        clear_inputs();
        @(posedge i_clk);

        // At this point, the DUT should have ack_owed_r set.
        // We can verify indirectly: when we later assert i_accepted,
        // o_ack should be asserted even without a new request.
        // First, let's check that o_ack is still 0 before acceptance.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: o_ack should be 0 before acceptance when ack is owed");
        end

        // Now apply i_accepted. This should cause o_ack to assert
        // because ack_owed_r is set and there is no new request.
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
        // ------------------------------------------------------------
        $display("Starting ack_owed_clear test");

        // First, set up ack_owed_r again by driving a write without acceptance
        drive_write(32'hB000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        @(posedge i_clk);

        // Clear request
        clear_inputs();
        @(posedge i_clk);

        // Now apply i_accepted to assert o_ack and clear ack_owed_r
        apply_accepted();
        @(posedge i_clk);

        // Check o_ack is asserted
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Expected o_ack=1 when i_accepted is high and ack is owed");
        end

        // Now deassert i_accepted. ack_owed_r should be cleared,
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

        // Additional corner: ack_owed should not be set if o_ack is already asserted
        // when the write is pushed. This can happen if a previous ack is still
        // being asserted. We'll test that ack_owed is not set in that case.
        $display("Starting ack_owed_not_set_when_o_ack_high test");

        // First, create a situation where o_ack is high.
        // Drive a write, get it accepted immediately.
        drive_write(32'hC000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        apply_accepted();
        @(posedge i_clk);

        // Check o_ack is high
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_not_set: Expected o_ack=1 when write is accepted immediately");
        end

        // Now drive another write while o_ack is still high (keep i_accepted high)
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
