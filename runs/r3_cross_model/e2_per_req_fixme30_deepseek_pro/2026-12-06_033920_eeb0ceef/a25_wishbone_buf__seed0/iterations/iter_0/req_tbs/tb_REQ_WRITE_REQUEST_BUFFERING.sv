module tb_REQ_WRITE_REQUEST_BUFFERING;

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

    // Expected buffer model
    typedef struct packed {
        logic        write;
        logic [127:0] wdata;
        logic [15:0]  be;
        logic [31:0]  addr;
    } buf_entry_t;

    buf_entry_t expected_buf [0:1];
    logic [1:0]  expected_wp;       // write pointer
    logic [1:0]  expected_rp;       // read pointer
    logic [1:0]  expected_used;     // number of used slots
    logic        expected_ack_owed;
    logic        expected_busy_reading;
    logic        expected_wait_rdata_valid;

    // Helper function to increment a 1-bit pointer (toggle)
    function automatic logic [0:0] inc_ptr(logic [0:0] ptr);
        return ptr + 1'b1;
    endfunction

    // Task to initialize expected state
    task automatic init_expected();
        expected_wp      = 2'b00;
        expected_rp      = 2'b00;
        expected_used    = 2'b00;
        expected_ack_owed = 1'b0;
        expected_busy_reading = 1'b0;
        expected_wait_rdata_valid = 1'b0;
        expected_buf[0]  = '0;
        expected_buf[1]  = '0;
    endtask

    // Task to reset DUT and expected state
    task automatic do_reset();
        i_clk   = 0;
        i_req   = 0;
        i_write = 0;
        i_wdata = '0;
        i_be    = '0;
        i_addr  = '0;
        i_accepted = 0;
        i_rdata = '0;
        i_rdata_valid = 0;
        init_expected();
        // Apply reset-like condition: drive all inputs low for a few cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a request on the input interface
    task automatic drive_request(
        input logic        write,
        input logic [127:0] wdata,
        input logic [15:0]  be,
        input logic [31:0]  addr
    );
        i_req   <= 1;
        i_write <= write;
        i_wdata <= wdata;
        i_be    <= be;
        i_addr  <= addr;
    endtask

    // Task to clear request inputs
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
        i_wdata <= '0;
        i_be    <= '0;
        i_addr  <= '0;
    endtask

    // Task to apply bus acceptance
    task automatic apply_accepted();
        i_accepted <= 1;
    endtask

    task automatic clear_accepted();
        i_accepted <= 0;
    endtask

    // Task to apply read data valid with data
    task automatic apply_rdata_valid(logic [127:0] rdata);
        i_rdata <= rdata;
        i_rdata_valid <= 1;
    endtask

    task automatic clear_rdata_valid();
        i_rdata <= '0;
        i_rdata_valid <= 0;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Task to check DUT outputs against expected buffer state
    // This models the combinational output logic based on expected state
    task automatic check_outputs();
        logic [127:0] exp_o_wdata;
        logic         exp_o_write;
        logic [15:0]  exp_o_be;
        logic [31:0]  exp_o_addr;
        logic         exp_o_valid;
        logic         exp_o_ack;

        // Determine expected outputs based on expected state
        if (expected_used > 0) begin
            // Buffer not empty: outputs come from buffer at read pointer
            exp_o_wdata = expected_buf[expected_rp[0]].wdata;
            exp_o_write = expected_buf[expected_rp[0]].write;
            exp_o_be    = expected_buf[expected_rp[0]].be;
            exp_o_addr  = expected_buf[expected_rp[0]].addr;
        end else begin
            // Buffer empty: outputs mirror inputs
            exp_o_wdata = i_wdata;
            exp_o_write = i_write;
            exp_o_be    = i_be;
            exp_o_addr  = i_addr;
        end

        // o_valid: high when (buffer not empty) OR (i_req and not busy_reading and not (buffer full and write))
        // busy_reading is set when a read request is accepted and cleared when rdata_valid
        // For simplicity, we compute expected o_valid based on the spec:
        // o_valid = (wbuf_used_r != 0) | (i_req & ~busy_reading_r & ~(wbuf_used_r == 2 & i_write));
        logic buffer_full;
        buffer_full = (expected_used == 2'b10); // 2 slots used
        exp_o_valid = (expected_used != 0) |
                      (i_req && !expected_busy_reading && !(buffer_full && i_write));

        // o_ack: generated when a write request is accepted (push) or when read data is valid
        // Also ack_owed_r can cause an ack.
        // According to spec: o_ack = (push & i_write) | (i_rdata_valid & wait_rdata_valid_r) | ack_owed_r;
        // But ack_owed_r is set when a write is accepted but not immediately acked due to buffer full?
        // Actually from spec: ack_owed_r is used to track whether an acknowledgment is owed for a write request
        // that was accepted but not immediately acknowledged due to the buffer being full.
        // We'll model push condition: push = i_req & ~busy_reading_r & ~(wbuf_used_r == 2 & i_write);
        logic push_cond;
        push_cond = i_req && !expected_busy_reading && !(buffer_full && i_write);
        exp_o_ack = (push_cond && i_write) |
                    (i_rdata_valid && expected_wait_rdata_valid) |
                    expected_ack_owed;

        // Check outputs
        if (o_wdata !== exp_o_wdata) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch: expected %h, got %h", exp_o_wdata, o_wdata);
        end
        if (o_write !== exp_o_write) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch: expected %b, got %b", exp_o_write, o_write);
        end
        if (o_be !== exp_o_be) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch: expected %h, got %h", exp_o_be, o_be);
        end
        if (o_addr !== exp_o_addr) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch: expected %h, got %h", exp_o_addr, o_addr);
        end
        if (o_valid !== exp_o_valid) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid mismatch: expected %b, got %b", exp_o_valid, o_valid);
        end
        if (o_ack !== exp_o_ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack mismatch: expected %b, got %b", exp_o_ack, o_ack);
        end
    endtask

    // Task to update expected state on a clock edge based on inputs and current expected state
    task automatic update_expected_state();
        logic push, pop;
        logic buffer_full;
        buffer_full = (expected_used == 2'b10);

        // push condition: i_req & ~busy_reading_r & ~(wbuf_used_r == 2 & i_write)
        push = i_req && !expected_busy_reading && !(buffer_full && i_write);

        // pop condition: o_valid & i_accepted & (wbuf_used_r != 0)
        // o_valid as computed in check_outputs, but we can recompute:
        logic o_valid_comb;
        o_valid_comb = (expected_used != 0) |
                       (i_req && !expected_busy_reading && !(buffer_full && i_write));
        pop = o_valid_comb && i_accepted && (expected_used != 0);

        // Handle push: store request at write pointer
        if (push) begin
            expected_buf[expected_wp[0]].write = i_write;
            expected_buf[expected_wp[0]].wdata = i_wdata;
            expected_buf[expected_wp[0]].be    = i_be;
            expected_buf[expected_wp[0]].addr  = i_addr;
            expected_wp = inc_ptr(expected_wp[0]);
            expected_used = expected_used + 2'b01;
        end

        // Handle pop: advance read pointer
        if (pop) begin
            expected_rp = inc_ptr(expected_rp[0]);
            expected_used = expected_used - 2'b01;
        end

        // Handle ack_owed_r
        // ack_owed_r is set when a write request is accepted (push & i_write) but o_ack cannot be asserted immediately?
        // Actually from spec: ack_owed_r is used to track whether an acknowledgment is owed for a write request
        // that was accepted but not immediately acknowledged due to the buffer being full.
        // Let's model: if push & i_write, ack is generated immediately (o_ack). But if buffer was full and write,
        // push is false, but i_accepted might still accept? The spec says: "ack_owed_r signal is used to track
        // whether an acknowledgment is owed for a write request that was accepted but not immediately acknowledged
        // due to the buffer being full."
        // This implies that when a write request comes and buffer is full, the request is not buffered (push=0),
        // but the bus might still accept the previous request? Actually, the ack_owed mechanism is for when
        // a write is accepted (i_accepted) but the buffer is full, so the request cannot be buffered yet,
        // but an ack is owed to the master. We'll model this:
        // If i_req & i_write & buffer_full & i_accepted & ~expected_busy_reading, then ack_owed_r should be set.
        // And ack_owed_r is cleared when o_ack is asserted due to ack_owed_r.
        // Let's implement this logic.

        // First, determine if ack_owed should be set this cycle:
        logic set_ack_owed;
        set_ack_owed = i_req && i_write && buffer_full && i_accepted && !expected_busy_reading;

        // Determine if ack_owed should be cleared: when o_ack is asserted due to ack_owed_r
        // o_ack due to ack_owed_r is expected_ack_owed itself (since it's a direct condition)
        // It will be cleared after the cycle where it was asserted.
        // We'll clear it if expected_ack_owed is 1 and we are not setting it again.
        if (set_ack_owed) begin
            expected_ack_owed = 1'b1;
        end else if (expected_ack_owed && !set_ack_owed) begin
            // It gets cleared when the ack is actually delivered? 
            // The spec: "ack_owed_r is used to track whether an acknowledgment is owed for a write request
            // that was accepted but not immediately acknowledged due to the buffer being full."
            // It likely remains asserted until the buffer has space and the ack can be given.
            // But o_ack = ... | ack_owed_r, so if ack_owed_r is high, o_ack is high.
            // Once o_ack is high, the master sees the ack. Then ack_owed_r should be cleared.
            // We'll clear it when o_ack is asserted due to ack_owed_r and the condition that set it is gone.
            // Actually, if ack_owed_r is high, o_ack is high. The master will see it and deassert i_req.
            // We'll clear ack_owed_r when i_req is deasserted (or next cycle after o_ack).
            // For simplicity, clear it when i_req goes low.
            if (!i_req) begin
                expected_ack_owed = 1'b0;
            end
        end

        // Handle busy_reading_r and wait_rdata_valid_r
        // busy_reading_r is set when a read request is valid and accepted (push & ~i_write & i_accepted)
        // It is cleared when read data is valid (i_rdata_valid)
        if (push && !i_write && i_accepted) begin
            expected_busy_reading = 1'b1;
            expected_wait_rdata_valid = 1'b1;
        end
        if (i_rdata_valid) begin
            expected_busy_reading = 1'b0;
            expected_wait_rdata_valid = 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        do_reset();

        // ------------------------------------------------------------
        // Test 1: write_request_with_buffer_space
        // Buffer is empty, issue a write request. It should be buffered.
        // ------------------------------------------------------------
        $display("Test 1: write_request_with_buffer_space");
        // Apply a write request
        @(posedge i_clk);
        drive_request(1'b1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'hDEAD_BEEF);
        // At this point, push should be true, buffer should accept
        // Check outputs before clock edge? We'll check after posedge where state updates.
        // We need to sample outputs after the posedge where request is applied.
        // Drive request at negedge to avoid races, then check after posedge.
        // Let's restructure: apply inputs at negedge, then at posedge state updates.
        // We'll use a consistent scheme: change inputs at negedge, then at posedge DUT samples.
        // But for simplicity, we'll apply at posedge and then wait one cycle for state update.
        // Actually, we should apply before the sampling edge. Let's apply at the start of the cycle,
        // then wait for posedge where DUT samples, then check outputs after that posedge.
        // We'll use: @(negedge i_clk) to set inputs, then @(posedge i_clk) to sample, then check.
        // Let's redo the testbench timing.

        // For now, we'll just apply at posedge and then wait one cycle, but that might be off.
        // Better: use non-blocking assignments and check after the edge.
        // Let's do: at negedge, set inputs. At posedge, DUT samples. After posedge, check outputs.
        // We'll implement a cycle-based approach.

        // Let's restart with proper timing.
        $display("Re-initializing with proper timing...");
        do_reset();

        // Test 1: write_request_with_buffer_space
        $display("Test 1: write_request_with_buffer_space");
        @(negedge i_clk);
        drive_request(1'b1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'hDEAD_BEEF);
        i_accepted <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        // After posedge, DUT should have sampled the request and updated state.
        // Update expected state accordingly.
        update_expected_state();
        // Check outputs after state update
        check_outputs();
        // Verify that the buffer now has one entry
        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Expected buffer used = 1, got %0d", expected_used);
        end
        if (expected_buf[0].wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered wdata mismatch");
        end
        if (expected_buf[0].addr !== 32'hDEAD_BEEF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered addr mismatch");
        end
        if (expected_buf[0].be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered be mismatch");
        end
        if (expected_buf[0].write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 1: Buffered write flag mismatch");
        end
        // Clear request
        @(negedge i_clk);
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // ------------------------------------------------------------
        // Test 2: write_request_buffer_one_slot
        // Buffer has one slot used, issue another write request.
        // It should be buffered in the second slot.
        // ------------------------------------------------------------
        $display("Test 2: write_request_buffer_one_slot");
        @(negedge i_clk);
        drive_request(1'b1, 128'h2222_3333_4444_5555_6666_7777_8888_9999, 16'h00FF, 32'hCAFE_BABE);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Expected buffer used = 2, got %0d", expected_used);
        end
        if (expected_buf[1].wdata !== 128'h2222_3333_4444_5555_6666_7777_8888_9999) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered wdata mismatch");
        end
        if (expected_buf[1].addr !== 32'hCAFE_BABE) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered addr mismatch");
        end
        if (expected_buf[1].be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered be mismatch");
        end
        if (expected_buf[1].write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 2: Buffered write flag mismatch");
        end
        // Clear request
        @(negedge i_clk);
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // ------------------------------------------------------------
        // Test 3: write_request_buffer_full
        // Buffer is full (2 entries). Issue a third write request.
        // It should NOT be buffered (push=0). o_valid should be high (buffer not empty).
        // Also test ack_owed mechanism if i_accepted is asserted.
        // ------------------------------------------------------------
        $display("Test 3: write_request_buffer_full");
        @(negedge i_clk);
        drive_request(1'b1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h1111_1111);
        i_accepted <= 1;  // Assert accepted to see if ack_owed is set
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        // Buffer should still be full (used=2)
        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected buffer used = 2, got %0d", expected_used);
        end
        // ack_owed should be set because write request while buffer full and accepted
        if (expected_ack_owed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected ack_owed = 1, got %0d", expected_ack_owed);
        end
        // o_ack should be high due to ack_owed
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected o_ack = 1 due to ack_owed");
        end
        // Clear request and accepted, ack_owed should clear when i_req goes low
        @(negedge i_clk);
        clear_request();
        clear_accepted();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_ack_owed !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3: Expected ack_owed = 0 after i_req deasserted");
        end

        // Now pop one entry to make space, then test buffering again.
        // To pop, we need o_valid & i_accepted & buffer not empty.
        // o_valid is high because buffer not empty.
        $display("Test 3a: Pop one entry from buffer");
        @(negedge i_clk);
        i_accepted <= 1;
        // No new request
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3a: Expected buffer used = 1 after pop, got %0d", expected_used);
        end
        // Clear accepted
        @(negedge i_clk);
        clear_accepted();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // Now buffer should have one slot free. Issue a write request, it should be buffered.
        $display("Test 3b: Buffer write after pop");
        @(negedge i_clk);
        drive_request(1'b1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h1234, 32'h2222_2222);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b10) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3b: Expected buffer used = 2, got %0d", expected_used);
        end
        // The new entry should be at the write pointer (which toggled)
        // Since we popped one, rp advanced to 1, wp was at 0? Let's track.
        // Actually after reset: wp=0, rp=0.
        // Test1: push -> wp=1, rp=0, used=1.
        // Test2: push -> wp=0, rp=0, used=2.
        // Test3: no push, no pop.
        // Test3a: pop -> wp=0, rp=1, used=1.
        // Test3b: push -> wp=1, rp=1, used=2.
        // So new entry should be at index 1 (wp=1 before push? wp was 0, after push wp=1, so stored at index 0? Wait: wp points to next write location. Before push, wp=0, so write at index 0. After push, wp=1.
        // Let's verify: after Test3a, used=1, rp=1, wp=0. So buffer[0] is free, buffer[1] holds the second entry from Test2.
        // Test3b push: write at wp=0, then wp becomes 1. So new data at index 0.
        if (expected_buf[0].wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 3b: Buffered wdata mismatch at index 0");
        end
        // Clear request
        @(negedge i_clk);
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // ------------------------------------------------------------
        // Test 4: buffered_read_request
        // Buffer has some entries, but we issue a read request.
        // Read requests are not buffered; they set busy_reading and wait for rdata_valid.
        // But the spec says: "Both read and write requests can be buffered."
        // Actually, the spec says: "Request fields are stored at the write pointer, which toggles on a push."
        // And push condition includes both read and write if buffer not full and not busy_reading.
        // So read requests CAN be buffered if buffer has space? But the internal working principle says:
        // "For read requests, the module forwards the request to the bus and waits for the data to be returned."
        // It might buffer read requests as well? Let's check the push condition: push = i_req & ~busy_reading_r & ~(wbuf_used_r == 2 & i_write);
        // This means if it's a read request, buffer full condition is not checked (since i_write=0, so (full & write) is false).
        // So read requests can be pushed even if buffer is full? That seems odd.
        // Actually, the spec says "Both read and write requests can be buffered." So we should test buffering a read request.
        // Let's reset and test buffering a read request when buffer has space.
        // ------------------------------------------------------------
        $display("Test 4: buffered_read_request");
        do_reset();
        // Issue a read request
        @(negedge i_clk);
        drive_request(1'b0, 128'h0, 16'h0, 32'hREAD_ADDR);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        // Buffer should now have one entry (the read request)
        if (expected_used != 2'b01) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Expected buffer used = 1 after read request, got %0d", expected_used);
        end
        if (expected_buf[0].write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Buffered read request write flag should be 0");
        end
        if (expected_buf[0].addr !== 32'hREAD_ADDR) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Buffered read addr mismatch");
        end
        // busy_reading should not be set yet because we haven't accepted? 
        // Actually, push sets busy_reading only if accepted? The spec: busy_reading_r is set when a read request is valid and accepted.
        // push is just buffering. The read request is buffered, but not yet accepted by the bus.
        // So busy_reading should be 0.
        if (expected_busy_reading !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 0 after buffering read");
        end
        // Now, to process the buffered read, we need to pop it and get it accepted.
        // o_valid is high (buffer not empty). Assert i_accepted.
        @(negedge i_clk);
        clear_request();
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        // After pop, buffer should be empty, and busy_reading should be set because a read was accepted.
        if (expected_used != 2'b00) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: Expected buffer empty after pop, got %0d", expected_used);
        end
        if (expected_busy_reading !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 1 after read accepted");
        end
        // Now provide read data
        @(negedge i_clk);
        clear_accepted();
        apply_rdata_valid(128'hREAD_DATA_1234);
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_busy_reading !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: busy_reading should be 0 after rdata_valid");
        end
        // o_rdata should reflect i_rdata? Actually o_rdata is output to master. It should be the read data.
        // The spec says: "Once the data is available, it is passed to the master device (o_rdata)".
        // We'll check o_rdata after rdata_valid.
        if (o_rdata !== 128'hREAD_DATA_1234) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 4: o_rdata mismatch, expected %h, got %h", 128'hREAD_DATA_1234, o_rdata);
        end
        // Clear rdata_valid
        @(negedge i_clk);
        clear_rdata_valid();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // ------------------------------------------------------------
        // Test 5: buffered_write_request
        // This is essentially the same as Test 1 and 2, but we specifically test
        // that write requests are correctly buffered and then popped.
        // We'll do a sequence: buffer two writes, then pop them one by one.
        // ------------------------------------------------------------
        $display("Test 5: buffered_write_request sequence");
        do_reset();
        // Buffer first write
        @(negedge i_clk);
        drive_request(1'b1, 128'hW1, 16'h1, 32'hA1);
        i_accepted <= 0;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b01) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=1");
        // Clear request
        @(negedge i_clk);
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // Buffer second write
        @(negedge i_clk);
        drive_request(1'b1, 128'hW2, 16'h2, 32'hA2);
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b10) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=2");
        @(negedge i_clk);
        clear_request();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // Now pop first write (should be W1)
        @(negedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b01) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=1 after first pop");
        // Check that the output during the pop was W1 (o_wdata, etc.)
        // We can check that o_wdata was W1 before pop? Actually, after pop, the outputs should reflect the next entry (W2).
        // But during the cycle when accepted was high, o_wdata should have been W1.
        // We'll check that the popped entry was correct by verifying the remaining buffer.
        // The remaining entry should be W2 at the read pointer.
        if (expected_buf[expected_rp[0]].wdata !== 128'hW2) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Remaining entry should be W2");
        end
        @(negedge i_clk);
        clear_accepted();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // Pop second write
        @(negedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        update_expected_state();
        check_outputs();
        if (expected_used != 2'b00) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Test 5: Expected used=0 after second pop");
        @(negedge i_clk);
        clear_accepted();
        @(posedge i_clk);
        update_expected_state();
        check_outputs();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

    // Update expected state and check outputs at every posedge clock for continuous monitoring
    // But we already do it in the test sequence. To avoid double update, we can do it only in the sequence.
    // However, to catch any unexpected behavior, we can add a continuous checker.
    // But the task-based approach in the sequence is sufficient.

endmodule
