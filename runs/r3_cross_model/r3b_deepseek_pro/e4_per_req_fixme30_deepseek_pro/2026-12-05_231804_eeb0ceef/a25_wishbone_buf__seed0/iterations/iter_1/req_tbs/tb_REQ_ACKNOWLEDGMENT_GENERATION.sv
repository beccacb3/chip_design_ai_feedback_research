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

        // Wait for reset-like state (DUT has no explicit reset, but we let it stabilize)
        repeat(5) @(posedge i_clk);

        // Run the three required scenarios
        test_ack_direct_write();
        test_ack_read_data_valid();
        test_ack_owed_pop();

        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        $finish;
    end

    // ---------------------------------------------------------------
    // Task: test_ack_direct_write
    // Scenario: When a write request arrives and the buffer is empty,
    // the request is accepted directly (i_accepted=1) and o_ack is
    // asserted. We hold i_accepted high for two cycles to avoid
    // race conditions and check o_ack in the second cycle.
    // ---------------------------------------------------------------
    task automatic test_ack_direct_write();
        $display("Running test_ack_direct_write...");

        // Drive a single write request with i_accepted=1.
        // Hold i_accepted for two cycles to ensure DUT samples it stable.
        @(posedge i_clk);
        i_req      <= 1;
        i_write    <= 1;
        i_wdata    <= 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be       <= 16'hFFFF;
        i_addr     <= 32'hDEAD_BEEF;
        i_accepted <= 1;

        // First cycle: request and acceptance are active
        @(posedge i_clk);
        // Deassert i_req, but keep i_accepted high for one more cycle
        i_req      <= 0;
        i_write    <= 0;
        // i_accepted remains 1

        // Second cycle: DUT should assert o_ack here
        @(posedge i_clk);
        i_accepted <= 0;

        // Check o_ack at this point (it should be 1)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted after direct write acceptance");
        end

        // Clear any remaining o_ack
        repeat(2) @(posedge i_clk);
        $display("test_ack_direct_write PASSED");
    endtask

    // ---------------------------------------------------------------
    // Task: test_ack_read_data_valid
    // Scenario: For a read request, o_ack is asserted when read data
    // becomes valid (i_rdata_valid=1). We drive a read request,
    // wait for acceptance, then provide valid read data and check
    // that o_ack is asserted.
    // ---------------------------------------------------------------
    task automatic test_ack_read_data_valid();
        $display("Running test_ack_read_data_valid...");

        // Drive a read request with i_accepted=1
        @(posedge i_clk);
        i_req      <= 1;
        i_write    <= 0;
        i_addr     <= 32'h1000_0000;
        i_accepted <= 1;

        @(posedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // Wait for o_valid to be asserted (DUT is requesting data)
        // Then provide valid read data
        wait(o_valid === 1'b1);
        @(posedge i_clk);
        i_rdata       <= 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;
        i_rdata_valid <= 1;

        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check that o_ack was asserted when i_rdata_valid was high
        // (o_ack should be asserted in the same cycle as i_rdata_valid
        //  or the following cycle)
        if (o_ack !== 1'b1) begin
            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid");
            end
        end

        // Clear state
        repeat(2) @(posedge i_clk);
        $display("test_ack_read_data_valid PASSED");
    endtask

    // ---------------------------------------------------------------
    // Task: test_ack_owed_pop
    // Scenario: When a write request is accepted (i_accepted=1) but
    // the buffer is full, the DUT sets an "ack_owed" flag. Later,
    // when a buffered request is popped (forwarded to bus and accepted),
    // the owed acknowledgment is asserted. We fill the buffer first
    // with two accepted writes, then send a third accepted write
    // that triggers ack_owed, then pop a request and verify o_ack.
    // ---------------------------------------------------------------
    task automatic test_ack_owed_pop();
        $display("Running test_ack_owed_pop...");

        // Step 1: Fill the buffer with two write requests.
        // Both must be accepted (i_accepted=1) to be buffered.
        // Buffer depth is 2.

        // First buffered write
        @(posedge i_clk);
        i_req      <= 1;
        i_write    <= 1;
        i_wdata    <= 128'h1;
        i_be       <= 16'h1;
        i_addr     <= 32'hA000_0000;
        i_accepted <= 1;

        @(posedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // Second buffered write
        @(posedge i_clk);
        i_req      <= 1;
        i_write    <= 1;
        i_wdata    <= 128'h2;
        i_be       <= 16'h2;
        i_addr     <= 32'hB000_0000;
        i_accepted <= 1;

        @(posedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // Now buffer should be full (wbuf_used_r == 2).
        // Third write: accepted by bus but buffer full -> ack_owed set.
        @(posedge i_clk);
        i_req      <= 1;
        i_write    <= 1;
        i_wdata    <= 128'h3;
        i_be       <= 16'h3;
        i_addr     <= 32'hC000_0000;
        i_accepted <= 1;

        @(posedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // At this point, ack_owed_r should be 1 internally.
        // Now we pop a buffered request by asserting i_accepted=1
        // when the DUT presents a valid output (o_valid=1).
        // This should cause the owed ack to be asserted (o_ack=1).

        // Wait for DUT to present a valid output (pop condition)
        wait(o_valid === 1'b1);
        @(posedge i_clk);
        i_accepted <= 1;  // Accept the popped request

        @(posedge i_clk);
        i_accepted <= 0;

        // Check that o_ack was asserted (the owed ack)
        if (o_ack !== 1'b1) begin
            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted for owed acknowledgment on pop");
            end
        end

        // Clear state
        repeat(2) @(posedge i_clk);
        $display("test_ack_owed_pop PASSED");
    endtask

endmodule
