`timescale 1ns / 1ps

module tb_a25_wishbone_buf;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic       [127:0]         i_wdata;
    logic       [15:0]          i_be;
    logic       [31:0]          i_addr;
    logic       [127:0]         o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic       [127:0]         o_wdata;
    logic       [15:0]          o_be;
    logic       [31:0]          o_addr;
    logic       [127:0]         i_rdata;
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
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;

        // Wait for reset-like state
        repeat(2) @(posedge i_clk);

        // Run all test sequences
        test_write_request_buffering();
        test_buffer_pop_forwarding();
        test_simultaneous_push_pop();
        test_ack_owed_management();
        test_output_mux_buffered_vs_direct();
        test_acknowledgment_generation();
        test_valid_output_control();
        test_read_data_forwarding();
        test_busy_reading_state();
        test_wait_rdata_valid_state();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Helper tasks
    task automatic drive_idle();
        i_req <= 0;
        i_write <= 0;
        i_wdata <= 128'h0;
        i_be <= 16'h0;
        i_addr <= 32'h0;
        i_accepted <= 0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    task automatic drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req <= 1;
        i_write <= 1;
        i_addr <= addr;
        i_wdata <= wdata;
        i_be <= be;
        i_accepted <= 0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    task automatic drive_read_request(input [31:0] addr);
        i_req <= 1;
        i_write <= 0;
        i_addr <= addr;
        i_wdata <= 128'h0;
        i_be <= 16'h0;
        i_accepted <= 0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    task automatic drive_accepted();
        i_accepted <= 1;
    endtask

    task automatic drive_rdata_valid(input [127:0] rdata);
        i_rdata <= rdata;
        i_rdata_valid <= 1;
    endtask

    // Wait for posedge and apply stimulus
    task automatic posedge_stimulus();
        @(posedge i_clk);
        #1; // small delay to avoid race
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING]
    task automatic test_write_request_buffering();
        $display("Running test_write_request_buffering...");

        // write_request_with_buffer_space: buffer empty, push a write
        drive_idle();
        posedge_stimulus();
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1111_2222_3333_4444, 16'hFFFF);
        posedge_stimulus();
        // After push, buffer should have 1 entry, outputs should reflect buffered request
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted after write push");
        if (o_write !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 after write push");
        if (o_addr !== 32'hA000_0000) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch after write push");
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1111_2222_3333_4444) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch after write push");
        if (o_be !== 16'hFFFF) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_be mismatch after write push");

        // write_request_buffer_one_slot: buffer has one slot used, push another
        drive_write_request(32'hB000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF);
        posedge_stimulus();
        // Now buffer should have 2 entries, outputs still reflect first buffered request
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted after second write push");
        if (o_write !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 after second write push");
        if (o_addr !== 32'hA000_0000) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch after second write push (should still be first)");
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1111_2222_3333_4444) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch after second write push");
        if (o_be !== 16'hFFFF) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_be mismatch after second write push");

        // write_request_buffer_full: buffer full, attempt another write, should not push
        drive_write_request(32'hC000_0000, 128'h5555_6666_7777_8888_9999_AAAA_BBBB_CCCC, 16'h0F0F);
        posedge_stimulus();
        // Outputs should remain unchanged (first entry)
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted when buffer full");
        if (o_addr !== 32'hA000_0000) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr changed when buffer full");
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1111_2222_3333_4444) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata changed when buffer full");

        // buffered_read_request: clear buffer and test read buffering
        // First, pop all entries by accepting them
        drive_idle();
        posedge_stimulus();
        // Accept first
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
        // Accept second
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        // Now buffer empty, push a read request
        drive_read_request(32'hD000_0000);
        posedge_stimulus();
        // Read request should be buffered (or directly handled, but spec says both can be buffered)
        // Check that valid is asserted and write is low
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted for buffered read");
        if (o_write !== 1'b0) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 0 for buffered read");
        if (o_addr !== 32'hD000_0000) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch for buffered read");

        // buffered_write_request: already covered above, but ensure write flag stored
        // Pop the read request
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        // Push a write and verify write flag in buffer
        drive_write_request(32'hE000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF);
        posedge_stimulus();
        if (o_write !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 for buffered write");
        // Pop it
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_BUFFER_POP_FORWARDING]
    task automatic test_buffer_pop_forwarding();
        $display("Running test_buffer_pop_forwarding...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // Push two writes
        drive_write_request(32'h1000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        posedge_stimulus();
        drive_write_request(32'h2000_0000, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h00FF);
        posedge_stimulus();

        // pop_buffered_request: accept first, should pop and forward second
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        // After pop, outputs should reflect second entry
        if (o_valid !== 1'b1) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not asserted after pop");
        if (o_addr !== 32'h2000_0000) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_addr mismatch after pop");
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_wdata mismatch after pop");
        if (o_be !== 16'h00FF) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_be mismatch after pop");

        // pop_with_multiple_buffered: accept second, buffer should become empty
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        // After second pop, buffer empty, valid should be 0 if no new request
        if (o_valid !== 1'b0) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not deasserted after buffer empty");
    endtask

    // [REQ_SIMULTANEOUS_PUSH_POP]
    task automatic test_simultaneous_push_pop();
        $display("Running test_simultaneous_push_pop...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // Push one write to have something in buffer
        drive_write_request(32'h3000_0000, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF);
        posedge_stimulus();

        // Now simultaneously: new request (push) and accept (pop)
        // Drive new write request and accepted high
        drive_write_request(32'h4000_0000, 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD, 16'h00FF);
        i_accepted <= 1;
        posedge_stimulus();
        // After this cycle, buffer used count should remain 1 (one popped, one pushed)
        // Outputs should reflect the newly pushed request (since pop happened first? Or push? Order depends on implementation)
        // According to spec: "When a push and pop occur simultaneously... buffer used count remains unchanged"
        // We just check that valid remains high and buffer not empty
        if (o_valid !== 1'b1) $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_valid not asserted after simultaneous push/pop");
        // The output could be either the old popped entry or the new pushed one, but since pop forwards, the new entry should be at the output after the simultaneous operation if pop happens first.
        // Actually, spec: "pop indicates that a request should be forwarded from the buffer to the bus." So pop removes from buffer and forwards. If push also happens, new entry is stored.
        // The output mux selects from buffer if non-empty. After simultaneous, buffer still has one entry (the new one). So output should be the new one.
        if (o_addr !== 32'h4000_0000) $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_addr mismatch after simultaneous push/pop");
        if (o_wdata !== 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD) $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_wdata mismatch after simultaneous push/pop");

        // Clean up: pop the remaining entry
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_ACK_OWED_MANAGEMENT]
    task automatic test_ack_owed_management();
        $display("Running test_ack_owed_management...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // ack_owed_set: push a write when o_ack is not asserted (buffer empty, direct ack might happen? Actually spec: "acknowledgment is owed when a write request is pushed while the output acknowledgment is not currently asserted.")
        // If buffer empty and write request comes, o_ack might be asserted immediately (direct accept). So ack_owed might not set. We need scenario where push happens but o_ack not asserted.
        // That occurs when buffer is not empty? Let's fill buffer first.
        drive_write_request(32'h5000_0000, 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE, 16'hFFFF);
        posedge_stimulus();
        // Now buffer has 1 entry, o_ack might be 0 because not accepted yet.
        // Push another write, this will be buffered, and o_ack is 0, so ack_owed should set.
        drive_write_request(32'h6000_0000, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'h00FF);
        posedge_stimulus();
        // We can't directly observe ack_owed_r, but we can observe behavior: when the first write is accepted, o_ack should assert for the second write later? Actually spec: "ack_owed_r is used to track whether an acknowledgment is owed for a write request that was accepted but not immediately acknowledged due to the buffer being full."
        // Wait, re-read: "An acknowledgment is owed when a write request is pushed while the output acknowledgment is not currently asserted. This occurs when a write is buffered but not immediately acknowledged. The owed acknowledgment is cleared when there is no new request and the output acknowledgment is asserted, indicating the pending write has been acknowledged."
        // So ack_owed set when push happens and o_ack is low. Then later, when no new request and o_ack asserts, it clears.
        // We can test by: after pushing second write, accept first (pop), then see if o_ack asserts for the second write without a new request.
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        // After pop, second write becomes output. o_ack should assert? Not necessarily, because o_ack is for completion. The spec says ack_owed cleared when o_ack asserted and no new request.
        // Let's check if o_ack asserts after pop when ack_owed is set. Actually, ack_owed causes an o_ack to be generated? See REQ_ACKNOWLEDGMENT_GENERATION: "acknowledgment is asserted when a previously owed acknowledgment is satisfied by a pop."
        // So after pop, o_ack should assert.
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACK_OWED_MANAGEMENT] FAIL: o_ack not asserted after pop with ack_owed");
        // ack_owed_clear: after this, ack_owed should be cleared. Next cycle with no new request, o_ack should deassert.
        drive_idle();
        posedge_stimulus();
        if (o_ack !== 1'b0) $fatal(1, "[REQ_ACK_OWED_MANAGEMENT] FAIL: o_ack not deasserted after ack_owed cleared");

        // Clean up: pop the remaining entry
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]
    task automatic test_output_mux_buffered_vs_direct();
        $display("Running test_output_mux_buffered_vs_direct...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // output_direct_write: buffer empty, drive write request, outputs should mirror inputs
        drive_write_request(32'h7000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hAAAA);
        posedge_stimulus();
        if (o_write !== 1'b1) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not 1 for direct write");
        if (o_addr !== 32'h7000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr mismatch for direct write");
        if (o_wdata !== 128'h1111_1111_1111_1111_1111_1111_1111_1111) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata mismatch for direct write");
        if (o_be !== 16'hAAAA) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be mismatch for direct write");

        // output_direct_read: buffer empty, drive read request, outputs should mirror inputs, but o_be should be all ones
        drive_idle();
        posedge_stimulus();
        // Accept the previous write to clear buffer? Actually it was direct, so it might have been accepted immediately if i_accepted was high? We didn't set i_accepted. So it might be buffered. Let's clear buffer first.
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        drive_read_request(32'h8000_0000);
        posedge_stimulus();
        if (o_write !== 1'b0) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not 0 for direct read");
        if (o_addr !== 32'h8000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr mismatch for direct read");
        if (o_be !== 16'hFFFF) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not all ones for direct read");

        // output_from_buffer: push a write, then check outputs come from buffer
        drive_idle();
        posedge_stimulus();
        // Accept the read to clear it
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        drive_write_request(32'h9000_0000, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'h5555);
        posedge_stimulus();
        // Now buffer has one entry. Drive idle inputs (i_req=0) and check outputs still reflect buffered request.
        drive_idle();
        posedge_stimulus();
        if (o_valid !== 1'b1) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_valid not asserted for buffered output");
        if (o_write !== 1'b1) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not 1 for buffered output");
        if (o_addr !== 32'h9000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr mismatch for buffered output");
        if (o_wdata !== 128'h2222_2222_2222_2222_2222_2222_2222_2222) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata mismatch for buffered output");
        if (o_be !== 16'h5555) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be mismatch for buffered output");

        // Clean up
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION]
    task automatic test_acknowledgment_generation();
        $display("Running test_acknowledgment_generation...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // ack_direct_write: buffer empty, drive write request, o_ack should assert immediately? Spec: "acknowledgment output is asserted when a write request is accepted directly (buffer empty)"
        // But direct accept means i_accepted must be high? Or does it mean the request is accepted by the module? The spec says "when a write request is accepted directly (buffer empty)". This likely means when the module accepts the write request (push into empty buffer) and acknowledges it immediately.
        // Let's test: drive write request with i_accepted=0, buffer empty. o_ack should assert?
        drive_write_request(32'hA000_0000, 128'h3333_3333_3333_3333_3333_3333_3333_3333, 16'hFFFF);
        posedge_stimulus();
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted for direct write");
        // Next cycle, o_ack should deassert if no new request
        drive_idle();
        posedge_stimulus();
        if (o_ack !== 1'b0) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not deasserted after direct write ack");

        // ack_read_data_valid: drive read request, then rdata_valid, o_ack should assert
        // First, pop the previous write
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        drive_read_request(32'hB000_0000);
        posedge_stimulus();
        // Now wait for rdata_valid
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'h4444_4444_4444_4444_4444_4444_4444_4444);
        posedge_stimulus();
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted on rdata_valid");
        // Clear
        drive_idle();
        posedge_stimulus();

        // ack_owed_pop: already tested in ack_owed_management, but verify again
        // Push two writes, first accepted, second should trigger ack_owed pop ack
        drive_write_request(32'hC000_0000, 128'h5555_5555_5555_5555_5555_5555_5555_5555, 16'hFFFF);
        posedge_stimulus();
        drive_write_request(32'hD000_0000, 128'h6666_6666_6666_6666_6666_6666_6666_6666, 16'h00FF);
        posedge_stimulus();
        // Accept first
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        // o_ack should assert due to ack_owed pop
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted for ack_owed pop");
        // Clean up
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_VALID_OUTPUT_CONTROL]
    task automatic test_valid_output_control();
        $display("Running test_valid_output_control...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // valid_with_new_request: drive write request, o_valid should assert
        drive_write_request(32'hE000_0000, 128'h7777_7777_7777_7777_7777_7777_7777_7777, 16'hFFFF);
        posedge_stimulus();
        if (o_valid !== 1'b1) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with new request");

        // valid_with_buffered: remove request, buffer still has entry, o_valid should remain high
        drive_idle();
        posedge_stimulus();
        if (o_valid !== 1'b1) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with buffered request");

        // valid_suppressed_waiting_rdata: start a read, then while waiting for rdata_valid, o_valid should be low
        // First, pop the write
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();

        drive_read_request(32'hF000_0000);
        posedge_stimulus();
        // After read request accepted, wait_rdata_valid_r should set, o_valid should deassert
        // But spec: "valid output is asserted when there is a buffered request or a new request, and the module is not waiting for read data to become valid."
        // So after read request is accepted (i_accepted high), wait_rdata_valid_r sets, and o_valid should go low.
        // We need to drive i_accepted to accept the read.
        drive_accepted();
        posedge_stimulus();
        // Now o_valid should be 0
        if (o_valid !== 1'b0) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not suppressed while waiting for rdata_valid");
        // Clean up: drive rdata_valid to complete read
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'h8888_8888_8888_8888_8888_8888_8888_8888);
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_READ_DATA_FORWARDING]
    task automatic test_read_data_forwarding();
        $display("Running test_read_data_forwarding...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // valid_zero_read_data: perform read, return zero data
        drive_read_request(32'h0000_1000);
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'h0);
        posedge_stimulus();
        if (o_rdata !== 128'h0) $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata not zero");
        drive_idle();
        posedge_stimulus();

        // valid_nonzero_read_data: perform another read, return nonzero data
        drive_read_request(32'h0000_2000);
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);
        posedge_stimulus();
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata mismatch for nonzero data");
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_BUSY_READING_STATE]
    task automatic test_busy_reading_state();
        $display("Running test_busy_reading_state...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // busy_reading_set: drive read request, when valid and write low, busy_reading should set
        drive_read_request(32'h0000_3000);
        posedge_stimulus();
        // We can't observe busy_reading_r directly, but we can infer from behavior: while busy_reading, new requests might be blocked? Spec: "busy_reading_r flag indicating that the module is currently handling a read request. It is set when a read request is valid and accepted, and cleared when the read data is valid."
        // Actually, it sets when valid read request is output (valid high, write low). Let's check if o_valid is high and o_write low.
        if (o_valid !== 1'b1 || o_write !== 1'b0) $fatal(1, "[REQ_BUSY_READING_STATE] FAIL: Read request not output as valid");
        // Now accept it
        drive_accepted();
        posedge_stimulus();
        // busy_reading should still be set until rdata_valid
        // busy_reading_clear: drive rdata_valid
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'h9999_9999_9999_9999_9999_9999_9999_9999);
        posedge_stimulus();
        // busy_reading should be cleared now. We can check by starting a new write request immediately; it should be accepted normally.
        drive_write_request(32'h0000_4000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        posedge_stimulus();
        if (o_valid !== 1'b1) $fatal(1, "[REQ_BUSY_READING_STATE] FAIL: Write request not accepted after busy_reading cleared");
        // Clean up
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

    // [REQ_WAIT_RDATA_VALID_STATE]
    task automatic test_wait_rdata_valid_state();
        $display("Running test_wait_rdata_valid_state...");

        // Ensure buffer empty
        drive_idle();
        posedge_stimulus();

        // wait_rdata_set: drive read request and accept it, wait_rdata_valid should set
        drive_read_request(32'h0000_5000);
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        // Now wait_rdata_valid should be set. We can check that o_valid is low (as per valid_suppressed_waiting_rdata).
        if (o_valid !== 1'b0) $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_valid not low while wait_rdata_valid set");

        // wait_rdata_clear: drive rdata_valid
        drive_idle();
        posedge_stimulus();
        drive_rdata_valid(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB);
        posedge_stimulus();
        // wait_rdata_valid should be cleared. o_ack should assert.
        if (o_ack !== 1'b1) $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_ack not asserted when rdata_valid clears wait_rdata_valid");
        // After this, new request should be accepted
        drive_write_request(32'h0000_6000, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF);
        posedge_stimulus();
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: New request not accepted after wait_rdata_valid cleared");
        // Clean up
        drive_idle();
        posedge_stimulus();
        drive_accepted();
        posedge_stimulus();
        drive_idle();
        posedge_stimulus();
    endtask

endmodule
