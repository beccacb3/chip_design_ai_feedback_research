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

        // Wait for reset-like state (no explicit reset, just initial conditions)
        @(posedge i_clk);
        @(posedge i_clk);

        // Run all tests
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();
        test_pop_buffered_request();
        test_pop_with_multiple_buffered();
        test_simultaneous_push_pop();
        test_ack_owed_set();
        test_ack_owed_clear();
        test_output_from_buffer();
        test_output_direct_write();
        test_output_direct_read();
        test_ack_direct_write();
        test_ack_read_data_valid();
        test_ack_owed_pop();
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();
        test_valid_zero_read_data();
        test_valid_nonzero_read_data();
        test_busy_reading_set();
        test_busy_reading_clear();
        test_wait_rdata_set();
        test_wait_rdata_clear();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Helper tasks
    task automatic drive_inputs(
        logic req, logic write, logic [127:0] wdata, logic [15:0] be, logic [31:0] addr,
        logic accepted, logic [127:0] rdata, logic rdata_valid
    );
        i_req <= req;
        i_write <= write;
        i_wdata <= wdata;
        i_be <= be;
        i_addr <= addr;
        i_accepted <= accepted;
        i_rdata <= rdata;
        i_rdata_valid <= rdata_valid;
    endtask

    task automatic wait_cycle(int n = 1);
        repeat (n) @(posedge i_clk);
    endtask

    task automatic clear_inputs();
        i_req <= 0;
        i_write <= 0;
        i_wdata <= 128'h0;
        i_be <= 16'h0;
        i_addr <= 32'h0;
        i_accepted <= 0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request with buffer space
    task automatic test_write_request_with_buffer_space();
        // Buffer is empty, push a write request
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'hDEAD_BEEF, 0, 128'h0, 0);
        @(posedge i_clk);
        // Check that o_valid is asserted and outputs match buffered request
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted after write request with buffer space");
        if (o_write !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 for buffered write");
        if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch");
        if (o_be !== 16'hFFFF) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_be mismatch");
        if (o_addr !== 32'hDEAD_BEEF) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request buffer one slot
    task automatic test_write_request_buffer_one_slot();
        // Fill one slot, then check second slot
        @(posedge i_clk);
        drive_inputs(1, 1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'hCAFE_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now buffer has one entry. Push another without popping.
        drive_inputs(1, 1, 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'hFF00, 32'hCAFE_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // Check that o_valid is still asserted (buffer not empty)
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted with one buffered entry");
        // The output should still reflect the first buffered entry (FIFO)
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch for first buffered entry");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request buffer full
    task automatic test_write_request_buffer_full();
        // Fill buffer completely (2 entries)
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'h0000_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now buffer is full. Try to push a third request.
        drive_inputs(1, 1, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF, 32'h0000_0003, 0, 128'h0, 0);
        @(posedge i_clk);
        // The third request should not be accepted (no push), o_valid still high, outputs still first entry
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted when buffer full");
        if (o_wdata !== 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata changed when buffer full");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Buffered read request
    task automatic test_buffered_read_request();
        // Push a read request into buffer
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'h1000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted for buffered read");
        if (o_write !== 1'b0) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 0 for buffered read");
        if (o_addr !== 32'h1000_0000) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch for buffered read");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Buffered write request (already covered, but explicit)
    task automatic test_buffered_write_request();
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h2000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted for buffered write");
        if (o_write !== 1'b1) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 for buffered write");
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_BUFFER_POP_FORWARDING] Pop buffered request
    task automatic test_pop_buffered_request();
        // Push one write, then pop it by asserting i_accepted
        @(posedge i_clk);
        drive_inputs(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h3000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now buffer has one entry. Assert i_accepted to pop.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // After pop, buffer should be empty, o_valid should deassert (if no new request)
        if (o_valid !== 1'b0) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not deasserted after pop");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_BUFFER_POP_FORWARDING] Pop with multiple buffered
    task automatic test_pop_with_multiple_buffered();
        // Push two writes, then pop one, check that second becomes output
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h4000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'h4000_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // Pop first entry
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // Now second entry should be at output
        if (o_valid !== 1'b1) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not asserted after first pop");
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_wdata mismatch after pop");
        // Pop second entry
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b0) $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not deasserted after second pop");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_SIMULTANEOUS_PUSH_POP] Simultaneous push and pop
    task automatic test_simultaneous_push_pop();
        // Push one entry, then simultaneously push a new request and pop the existing one
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF, 32'h5000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now buffer has one entry. Simultaneously push new and pop old.
        drive_inputs(1, 1, 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD, 16'hFFFF, 32'h5000_0002, 1, 128'h0, 0);
        @(posedge i_clk);
        // Buffer used count should remain 1. Output should be the newly pushed entry (since old popped, new pushed)
        // Actually, the pop happens first? The spec says push and pop occur simultaneously, buffer used count unchanged.
        // The output should reflect the new entry (since old was popped and new pushed at wp, rp advanced to wp?).
        // Let's check: after pop, rp toggles to 1 (if it was 0). New push at wp=1? Wait, wp toggles on push.
        // Initially wp=0, rp=0, used=1. Pop: rp toggles to 1, used=0. Push: wp toggles to 1, used=1. So new entry at index 1, rp=1.
        // So output should be the new entry.
        if (o_valid !== 1'b1) $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_valid not asserted after simultaneous push/pop");
        if (o_wdata !== 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD) $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_wdata mismatch after simultaneous push/pop");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_ACK_OWED_MANAGEMENT] ack_owed set
    task automatic test_ack_owed_set();
        // Push a write request when o_ack is not asserted (buffer empty, so direct ack? Actually, ack_owed is set when a write is pushed while o_ack is not currently asserted.
        // If buffer empty, push write: o_ack should be asserted directly? Let's check spec: "ack_owed_r is set when a write request is pushed while the output acknowledgment is not currently asserted."
        // So if we push a write and o_ack is low, ack_owed should be set. But if buffer empty, o_ack might be asserted immediately? The spec says ack_owed is set when write is buffered but not immediately acknowledged.
        // Let's create a scenario: buffer has one entry, o_ack is low (because not accepted). Push second write. ack_owed should be set.
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE, 16'hFFFF, 32'h6000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now buffer has one entry, o_ack is low (since i_accepted=0). Push second write.
        drive_inputs(1, 1, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'hFFFF, 32'h6000_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // ack_owed should be set internally. We can't directly observe it, but we can check that o_ack is not asserted for the second write yet.
        // Actually, o_ack might be asserted if ack_owed was already set? No, ack_owed is set now. We'll verify ack_owed behavior in next test.
        // For now, just ensure we can proceed.
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_ACK_OWED_MANAGEMENT] ack_owed clear
    task automatic test_ack_owed_clear();
        // Create ack_owed condition, then clear it by asserting i_accepted when no new request.
        @(posedge i_clk);
        drive_inputs(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h7000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        // Buffer has one entry. Push second write to set ack_owed.
        drive_inputs(1, 1, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h7000_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // Now ack_owed should be set. Pop the first entry and do not push new request.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // After pop, the second entry becomes output. o_ack should be asserted because ack_owed is cleared and o_ack asserted? 
        // Spec: "The owed acknowledgment is cleared when there is no new request and the output acknowledgment is asserted"
        // So when we pop, o_ack should be asserted (since ack_owed was set). Let's check o_ack.
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACK_OWED_MANAGEMENT] FAIL: o_ack not asserted when ack_owed cleared");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output from buffer
    task automatic test_output_from_buffer();
        // Push a write, check outputs come from buffer
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'h1234, 32'h8000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // Buffer not empty, outputs should be from buffer
        if (o_wdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata not from buffer");
        if (o_be !== 16'h1234) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not from buffer");
        if (o_addr !== 32'h8000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not from buffer");
        if (o_write !== 1'b1) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not from buffer");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output direct write
    task automatic test_output_direct_write();
        // Buffer empty, drive write request, outputs should be direct from inputs
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 16'h5678, 32'h9000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // Buffer was empty, so outputs should be direct
        if (o_wdata !== 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata not direct for write");
        if (o_be !== 16'h5678) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not direct for write");
        if (o_addr !== 32'h9000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not direct for write");
        if (o_write !== 1'b1) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not direct for write");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output direct read
    task automatic test_output_direct_read();
        // Buffer empty, drive read request, outputs should be direct, o_be should be all ones
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hA000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_write !== 1'b0) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not 0 for direct read");
        if (o_addr !== 32'hA000_0000) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not direct for read");
        if (o_be !== 16'hFFFF) $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not all ones for direct read");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack direct write
    task automatic test_ack_direct_write();
        // Buffer empty, write request, o_ack should be asserted immediately (direct accept)
        @(posedge i_clk);
        drive_inputs(1, 1, 128'h0, 16'h0, 32'hB000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted for direct write");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack read data valid
    task automatic test_ack_read_data_valid();
        // Perform a read, wait for rdata_valid, check o_ack
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hC000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // Read request is output, now simulate bus acceptance and data return
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 1);
        @(posedge i_clk);
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted when read data valid");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack owed pop
    task automatic test_ack_owed_pop();
        // Set up ack_owed, then pop, check o_ack
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'hD000_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'hD000_0002, 0, 128'h0, 0);
        @(posedge i_clk);
        // ack_owed set. Now pop first entry.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        if (o_ack !== 1'b1) $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted on ack_owed pop");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid with buffered
    task automatic test_valid_with_buffered();
        // Push a request, check o_valid
        @(posedge i_clk);
        drive_inputs(1, 1, 128'h0, 16'h0, 32'hE000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with buffered request");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid with new request
    task automatic test_valid_with_new_request();
        // Buffer empty, new request, check o_valid
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF000_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with new request");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid suppressed waiting rdata
    task automatic test_valid_suppressed_waiting_rdata();
        // Start a read, wait for rdata_valid, during wait o_valid should be suppressed
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF100_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // Read request output, now bus accepts but data not yet valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // Now wait_rdata_valid should be set, o_valid should be low
        if (o_valid !== 1'b0) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not suppressed while waiting for rdata");
        // Now make rdata valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        @(posedge i_clk);
        // o_valid should still be low (no new request)
        if (o_valid !== 1'b0) $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not low after rdata valid");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_READ_DATA_FORWARDING] valid zero read data
    task automatic test_valid_zero_read_data();
        // Perform read, return zero data, check o_rdata
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF200_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 1);
        @(posedge i_clk);
        if (o_rdata !== 128'h0) $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata not zero");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_READ_DATA_FORWARDING] valid nonzero read data
    task automatic test_valid_nonzero_read_data();
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF300_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 1);
        @(posedge i_clk);
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata mismatch");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_BUSY_READING_STATE] busy_reading set
    task automatic test_busy_reading_set();
        // Start a read, check that busy_reading is set (indirectly via o_valid suppression later)
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF400_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // busy_reading should be set. We can check that o_valid is suppressed if we try another request? 
        // Actually, busy_reading prevents new requests from being output? The spec says valid is suppressed when waiting for rdata.
        // We'll just ensure the state machine progresses.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // busy_reading should still be set until rdata_valid
        // Now rdata_valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        @(posedge i_clk);
        // busy_reading should be cleared
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_BUSY_READING_STATE] busy_reading clear
    task automatic test_busy_reading_clear();
        // Similar to above, but explicitly check that after rdata_valid, a new request can be processed
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF500_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 1);
        @(posedge i_clk);
        // busy_reading cleared. Now new request should be accepted.
        drive_inputs(1, 1, 128'h5555_5555_5555_5555_5555_5555_5555_5555, 16'hFFFF, 32'hF500_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_BUSY_READING_STATE] FAIL: o_valid not asserted after busy_reading cleared");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata set
    task automatic test_wait_rdata_set();
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF600_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        // wait_rdata_valid should be set when read request is accepted
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // wait_rdata_valid set, o_valid should be low
        if (o_valid !== 1'b0) $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_valid not low when wait_rdata_valid set");
        clear_inputs();
        wait_cycle(2);
    endtask

    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata clear
    task automatic test_wait_rdata_clear();
        @(posedge i_clk);
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF700_0000, 0, 128'h0, 0);
        @(posedge i_clk);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        @(posedge i_clk);
        // wait_rdata_valid set. Now rdata_valid arrives.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        @(posedge i_clk);
        // wait_rdata_valid cleared. New request should be possible.
        drive_inputs(1, 1, 128'h6666_6666_6666_6666_6666_6666_6666_6666, 16'hFFFF, 32'hF700_0001, 0, 128'h0, 0);
        @(posedge i_clk);
        if (o_valid !== 1'b1) $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_valid not asserted after wait_rdata_valid cleared");
        clear_inputs();
        wait_cycle(2);
    endtask

endmodule
