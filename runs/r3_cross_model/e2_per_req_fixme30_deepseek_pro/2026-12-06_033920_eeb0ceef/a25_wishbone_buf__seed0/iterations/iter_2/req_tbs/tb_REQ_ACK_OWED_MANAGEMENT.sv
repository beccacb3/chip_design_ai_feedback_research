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

    // Task to initialize all inputs
    task automatic init_inputs();
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
    endtask

    // Task to drive a write request on negedge
    task automatic drive_write_request(
        input [127:0] wdata,
        input [15:0]  be,
        input [31:0]  addr
    );
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be    = be;
        i_addr  = addr;
    endtask

    // Task to deassert request on negedge
    task automatic deassert_req();
        @(negedge i_clk);
        i_req = 0;
    endtask

    // Task to set i_accepted on negedge
    task automatic set_accepted(logic val);
        @(negedge i_clk);
        i_accepted = val;
    endtask

    // Task to wait for positive edge and check o_ack value
    task automatic check_o_ack(logic expected, string msg);
        @(posedge i_clk);
        if (o_ack !== expected) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] %s", msg);
        end
    endtask

    // Task to wait for negative edge and check o_ack value (for combinational checks)
    task automatic check_o_ack_negedge(logic expected, string msg);
        @(negedge i_clk);
        if (o_ack !== expected) begin
            $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] %s", msg);
        end
    endtask

    // Test stimulus
    initial begin
        // Initialize clock and inputs
        i_clk = 0;
        init_inputs();

        // Wait for stabilization
        repeat(5) @(posedge i_clk);

        // =============================================
        // Test 1: ack_owed_set
        // Description: An acknowledgment is owed when a write request is pushed
        // while the output acknowledgment is not currently asserted.
        // This occurs when a write is buffered but not immediately acknowledged.
        // We verify indirectly: after buffering a write with i_accepted=0,
        // asserting i_accepted later causes o_ack to assert, and then
        // o_ack deasserts when the owed ack is cleared with no new request.
        // =============================================
        $display("Starting Test 1: ack_owed_set");

        // Drive a write request with i_accepted=0
        drive_write_request(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_1111_2222,
                            16'hFFFF, 32'hDEAD_BEEF);
        i_accepted = 0;

        // Wait one cycle for the request to be sampled by DUT
        @(posedge i_clk);

        // Deassert i_req, keep i_accepted low
        deassert_req();

        // Wait a cycle for DUT to process deassertion
        @(posedge i_clk);

        // Now assert i_accepted to allow the buffered write to proceed
        set_accepted(1);

        // Wait for DUT to sample i_accepted and update o_ack
        // o_ack may be registered, so wait one full cycle
        @(posedge i_clk);

        // Check o_ack is asserted (owed ack being cleared)
        // Sample at negedge to avoid race if o_ack is combinational
        check_o_ack_negedge(1'b1, "Test 1: o_ack should be asserted after i_accepted when owed ack exists");

        // Deassert i_accepted
        set_accepted(0);

        // Wait for DUT to process i_accepted deassertion
        @(posedge i_clk);

        // Check o_ack deasserts because owed ack is cleared and no new request
        check_o_ack_negedge(1'b0, "Test 1: o_ack should be deasserted after owed ack is cleared");

        $display("Test 1 PASSED");

        // =============================================
        // Test 2: ack_owed_clear
        // Description: The owed acknowledgment is cleared when there is no new request
        // and the output acknowledgment is asserted, indicating the pending write
        // has been acknowledged.
        // =============================================
        $display("Starting Test 2: ack_owed_clear");

        // Create a situation where ack_owed_r is set
        drive_write_request(128'h1111_2222_3333_4444_5555_6666_7777_8888,
                            16'h00FF, 32'hCAFE_BABE);
        i_accepted = 0;

        @(posedge i_clk);

        // Deassert i_req
        deassert_req();

        @(posedge i_clk);

        // Now we have a pending write in buffer, ack_owed_r=1.
        // To clear ack_owed_r, we need: no new request (i_req=0) AND o_ack asserted.
        // Assert i_accepted to allow the buffered write to be output and acknowledged.
        set_accepted(1);

        // Wait for DUT to sample i_accepted and assert o_ack
        @(posedge i_clk);

        // Check o_ack is asserted
        check_o_ack_negedge(1'b1, "Test 2: o_ack should be asserted when i_accepted and owed ack exists");

        // Now, with i_req=0 and o_ack=1, ack_owed_r should be cleared.
        // In the next cycle, o_ack should deassert because ack_owed_r is cleared
        // and no new request.
        set_accepted(0);

        @(posedge i_clk);

        check_o_ack_negedge(1'b0, "Test 2: o_ack should be deasserted after owed ack cleared");

        $display("Test 2 PASSED");

        // =============================================
        // Test 3: ack_owed_set with back-to-back writes
        // =============================================
        $display("Starting Test 3: ack_owed_set with back-to-back writes");

        // Drive first write request
        drive_write_request(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA,
                            16'hFFFF, 32'h0000_0001);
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
        deassert_req();

        @(posedge i_clk);

        // Now assert i_accepted to drain buffer
        set_accepted(1);

        // Wait for DUT to sample and process
        @(posedge i_clk);

        // First buffered write should be output and acknowledged
        check_o_ack_negedge(1'b1, "Test 3: o_ack should be asserted for first buffered write");

        // Keep i_accepted=1 to drain second write
        @(posedge i_clk);
        check_o_ack_negedge(1'b1, "Test 3: o_ack should be asserted for second buffered write");

        // Now deassert i_accepted
        set_accepted(0);

        @(posedge i_clk);

        check_o_ack_negedge(1'b0, "Test 3: o_ack should be deasserted after all owed acks cleared");

        $display("Test 3 PASSED");

        // =============================================
        // Test 4: ack_owed_clear blocked by new request
        // The spec says: cleared when there is NO new request and o_ack asserted.
        // If a new request arrives, ack_owed_r should NOT be cleared.
        // =============================================
        $display("Starting Test 4: ack_owed_clear blocked by new request");

        // Create owed ack
        drive_write_request(128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC,
                            16'hFFFF, 32'h0000_0003);
        i_accepted = 0;

        @(posedge i_clk);
        // ack_owed_r set

        // Deassert i_req
        deassert_req();

        @(posedge i_clk);

        // Assert i_accepted to get o_ack
        set_accepted(1);

        // Wait for DUT to sample i_accepted
        @(posedge i_clk);

        // o_ack should be asserted
        check_o_ack_negedge(1'b1, "Test 4: o_ack should be asserted");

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
        // We verify by later checking that o_ack is still asserted when i_accepted=1 again.

        // Deassert i_req
        deassert_req();

        @(posedge i_clk);

        // Assert i_accepted to drain
        set_accepted(1);

        @(posedge i_clk);

        check_o_ack_negedge(1'b1, "Test 4: o_ack should be asserted for the new buffered write");

        // Now clear
        set_accepted(0);

        @(posedge i_clk);

        check_o_ack_negedge(1'b0, "Test 4: o_ack should be deasserted after final owed ack cleared");

        $display("Test 4 PASSED");

        // =============================================
        // Test 5: ack_owed_set with immediate acceptance
        // Verify that when i_accepted=1 during a write request,
        // the write may be accepted immediately without setting ack_owed_r,
        // and o_ack asserts promptly.
        // =============================================
        $display("Starting Test 5: ack_owed_set with immediate acceptance");

        // Drive a write request with i_accepted=1
        @(negedge i_clk);
        i_req      = 1;
        i_write    = 1;
        i_wdata    = 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE;
        i_be       = 16'hFFFF;
        i_addr     = 32'h0000_0005;
        i_accepted = 1;

        // Wait for the request to be processed by DUT
        @(posedge i_clk);

        // Deassert i_req and i_accepted
        @(negedge i_clk);
        i_req      = 0;
        i_accepted = 0;

        // After immediate acceptance, o_ack should have been asserted
        // and then deasserted when no new request exists.
        @(posedge i_clk);
        check_o_ack_negedge(1'b0, "Test 5: o_ack should be deasserted after immediate write completion");

        $display("Test 5 PASSED");

        // =============================================
        // Test 6: Multiple owed acks cleared in sequence
        // Fill buffer with two writes, then drain and verify
        // o_ack asserts twice and then deasserts.
        // =============================================
        $display("Starting Test 6: Multiple owed acks cleared in sequence");

        // First write
        drive_write_request(128'h1111_1111_1111_1111_1111_1111_1111_1111,
                            16'hFFFF, 32'h0000_0010);
        i_accepted = 0;
        @(posedge i_clk);

        // Second write (back-to-back)
        @(negedge i_clk);
        i_wdata = 128'h2222_2222_2222_2222_2222_2222_2222_2222;
        i_be    = 16'h00FF;
        i_addr  = 32'h0000_0020;
        @(posedge i_clk);

        // Deassert i_req
        deassert_req();

        @(posedge i_clk);

        // Drain first write
        set_accepted(1);
        @(posedge i_clk);
        check_o_ack_negedge(1'b1, "Test 6: o_ack should be asserted for first buffered write");

        // Drain second write (keep i_accepted=1)
        @(posedge i_clk);
        check_o_ack_negedge(1'b1, "Test 6: o_ack should be asserted for second buffered write");

        // Deassert i_accepted
        set_accepted(0);
        @(posedge i_clk);
        check_o_ack_negedge(1'b0, "Test 6: o_ack should be deasserted after all owed acks cleared");

        $display("Test 6 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        $finish;
    end

endmodule
