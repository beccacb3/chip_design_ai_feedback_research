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

        // Apply reset-like idle state for a few cycles
        repeat(5) @(posedge i_clk);

        // Run the three required scenarios
        test_ack_direct_write();
        test_ack_read_data_valid();
        test_ack_owed_pop();

        $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
        $finish;
    end

    // ------------------------------------------------------------
    // Task: test_ack_direct_write
    // Scenario: When a write request arrives and the buffer is empty,
    // the request is accepted directly (i_accepted=1) and o_ack
    // should be asserted in the same cycle.
    // ------------------------------------------------------------
    task automatic test_ack_direct_write();
        $display("Running test_ack_direct_write...");

        // Ensure buffer is empty (after reset/idle it should be)
        // Drive a write request with buffer empty
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be    = 16'hFFFF;
        i_addr  = 32'hDEAD_BEEF;
        i_accepted = 1;  // Bus accepts immediately

        @(posedge i_clk);
        // Check o_ack is asserted in this cycle
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted when write accepted directly (buffer empty)");
        end

        // Check o_valid is also asserted (request is valid on bus)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_valid not asserted when write accepted directly");
        end

        // Deassert request and accepted
        @(negedge i_clk);
        i_req      = 0;
        i_write    = 0;
        i_accepted = 0;

        // Wait a cycle and ensure o_ack deasserts
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not deasserted after request removed");
        end

        $display("test_ack_direct_write PASSED");
    endtask

    // ------------------------------------------------------------
    // Task: test_ack_read_data_valid
    // Scenario: For a read request, o_ack is asserted when
    // i_rdata_valid becomes high (read data is valid).
    // ------------------------------------------------------------
    task automatic test_ack_read_data_valid();
        $display("Running test_ack_read_data_valid...");

        // Drive a read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'h1000_0000;
        i_accepted = 1;  // Bus accepts the read request

        @(posedge i_clk);
        // At this point, the read request is accepted. o_ack should NOT be asserted yet
        // because read data is not valid.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack asserted before read data valid");
        end

        // Deassert request, keep accepted low for now
        @(negedge i_clk);
        i_req      = 0;
        i_accepted = 0;

        // Now provide valid read data
        @(negedge i_clk);
        i_rdata       = 128'h1234_5678_9ABC_DEF0_1122_3344_5566_7788;
        i_rdata_valid = 1;

        @(posedge i_clk);
        // o_ack should be asserted now because read data is valid
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid");
        end

        // Check o_rdata matches i_rdata
        if (o_rdata !== i_rdata) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_rdata does not match i_rdata");
        end

        // Deassert rdata_valid
        @(negedge i_clk);
        i_rdata_valid = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not deasserted after rdata_valid removed");
        end

        $display("test_ack_read_data_valid PASSED");
    endtask

    // ------------------------------------------------------------
    // Task: test_ack_owed_pop
    // Scenario: When a write request is buffered because the bus
    // is not ready (i_accepted=0) and the buffer is not empty,
    // an acknowledgment is owed. When the buffered request is
    // later popped (i_accepted=1 while buffer has data), o_ack
    // is asserted to satisfy the owed acknowledgment.
    //
    // Corrected approach:
    // 1. Fill the buffer with one write request that is NOT accepted
    //    (i_accepted=0). This forces the request into the buffer.
    //    o_ack may assert here because the buffer accepted the request.
    // 2. Present a second write request with i_accepted=0 while
    //    buffer is NOT empty. This request cannot be buffered
    //    (buffer full), so o_ack should remain low, and an ack
    //    becomes owed.
    // 3. Later, pop the buffered request with i_accepted=1.
    //    o_ack should assert to satisfy the owed ack.
    // ------------------------------------------------------------
    task automatic test_ack_owed_pop();
        $display("Running test_ack_owed_pop...");

        // Step 1: Fill buffer with one write request that is NOT accepted.
        // i_accepted=0 means the bus does not accept, so the request
        // must be buffered. This consumes one buffer slot.
        @(negedge i_clk);
        i_req      = 1;
        i_write    = 1;
        i_wdata    = 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA;
        i_be       = 16'hFFFF;
        i_addr     = 32'h3000_0000;
        i_accepted = 0;  // Bus does NOT accept, forces buffering

        @(posedge i_clk);
        // The request should be buffered. o_ack may assert because
        // the buffer accepted the request (successfully buffered).
        // We do not check o_ack here; it is implementation-dependent.

        // Deassert request
        @(negedge i_clk);
        i_req      = 0;
        i_write    = 0;
        i_accepted = 0;

        // Wait one cycle to let internal state settle
        @(posedge i_clk);

        // Step 2: Present a second write request with i_accepted=0.
        // The buffer should now be non-empty (one entry pending).
        // This second request cannot be buffered because buffer is full,
        // and bus does not accept, so o_ack should remain low.
        // An acknowledgment becomes owed for this rejected request.
        @(negedge i_clk);
        i_req      = 1;
        i_write    = 1;
        i_wdata    = 128'hF00D_BEEF_CAFE_BABE_DEAD_C0DE_1234_5678;
        i_be       = 16'h00FF;
        i_addr     = 32'h2000_0000;
        i_accepted = 0;  // Bus does NOT accept

        @(posedge i_clk);
        // o_ack should NOT be asserted because buffer is full
        // and bus did not accept. An ack is now owed.
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack asserted when write not accepted (buffer not empty)");
        end

        // Deassert request
        @(negedge i_clk);
        i_req = 0;

        // Step 3: Pop the buffered request by asserting i_accepted.
        // The DUT should then assert o_ack to satisfy the owed ack
        // from the rejected second request.
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        // Check o_ack is asserted (owed ack satisfied by pop)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted when buffered write popped (owed ack)");
        end

        // Check that o_valid is also asserted (buffered request is now on bus)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_valid not asserted when buffered write popped");
        end

        // Verify output data matches the first buffered write
        if (o_wdata !== 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_wdata mismatch");
        end
        if (o_addr !== 32'h3000_0000) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_addr mismatch");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_be mismatch");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_write not high for write");
        end

        // Deassert accepted
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not deasserted after pop complete");
        end

        $display("test_ack_owed_pop PASSED");
    endtask

endmodule
