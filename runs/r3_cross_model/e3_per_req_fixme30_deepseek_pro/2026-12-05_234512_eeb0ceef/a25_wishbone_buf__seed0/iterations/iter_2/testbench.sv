`timescale 1ns/1ps

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
    reg __req_done = 1'b0;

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

    // Task to reset the DUT (apply initial conditions and wait)
    task automatic reset_dut();
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
        // Apply reset-like state: drive inputs low for a few cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request on the input interface
    task automatic drive_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear input request signals
    task automatic clear_input_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to wait for o_ack with timeout
    task automatic wait_for_ack(input int max_cycles);
        int cycle_count;
        cycle_count = 0;
        while (o_ack !== 1'b1 && cycle_count < max_cycles) begin
            @(posedge i_clk);
            cycle_count = cycle_count + 1;
        end
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_ack not asserted within %0d cycles.", max_cycles); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();

        // ------------------------------------------------------------
        // Test: Simultaneous Push and Pop
        // Description: When a push and pop occur simultaneously (a new
        // request is buffered while an existing buffered request is
        // forwarded and accepted), the buffer used count remains
        // unchanged since one entry is added and one is removed.
        // ------------------------------------------------------------

        $display("Starting REQ_SIMULTANEOUS_PUSH_POP test...");

        // Step 1: Push a first write request into the buffer.
        // Drive a write request. The DUT should accept it (o_ack) and
        // buffer it because i_accepted is low initially.
        @(posedge i_clk);
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001, 16'hFFFF);
        @(posedge i_clk);
        // Wait for o_ack to indicate the request was accepted (buffered)
        wait_for_ack(5);
        // Clear input request after it's been accepted
        clear_input_request();
        @(posedge i_clk);

        // Now the buffer should have 1 entry (used count = 1).
        // The DUT should present this buffered request on the output
        // (o_valid should be high, o_write=1, o_addr, o_wdata, o_be
        // matching the first request).
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not asserted after buffering first write."); end
        end
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for buffered write."); end
        end
        if (o_addr !== 32'hA000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for first buffered write."); end
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for first buffered write."); end
        end
        if (o_be !== 16'hFFFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for first buffered write."); end
        end

        // Step 2: Prepare for simultaneous push and pop.
        // We will drive a second write request (to be pushed) while
        // simultaneously asserting i_accepted to pop the first request.
        // The buffer used count should remain 1 after this cycle.

        // Drive the second write request on the input
        @(posedge i_clk);
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        // Assert i_accepted to accept the currently presented (first) request
        i_accepted <= 1;

        // Wait for the DUT to process the simultaneous push/pop.
        // The DUT should acknowledge the new write request (push) and
        // pop the first request because i_accepted was high.
        // We wait for o_ack to be asserted for the second request.
        wait_for_ack(5);

        // After this cycle, the first request is popped, second is pushed.
        // The output should now reflect the second request (since buffer
        // is not empty, it presents the next entry).
        // Clear input request and i_accepted
        clear_input_request();
        i_accepted <= 0;
        @(posedge i_clk);

        // Check that o_valid is still high (buffer not empty)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid deasserted after simultaneous push/pop; buffer should not be empty.");
        end
        // Check that the output now corresponds to the second write request
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for second buffered write after simultaneous push/pop."); end
        end
        if (o_addr !== 32'hB000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for second buffered write after simultaneous push/pop."); end
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for second buffered write after simultaneous push/pop."); end
        end
        if (o_be !== 16'h00FF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for second buffered write after simultaneous push/pop."); end
        end

        // Step 3: Verify that the buffer used count is indeed 1 by
        // popping the remaining entry and checking that the buffer
        // becomes empty.
        // Assert i_accepted to pop the second request
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        // After popping, the buffer should be empty, o_valid should go low.
        // Wait a couple of cycles for the DUT to update o_valid.
        repeat(2) @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not deasserted after popping the last entry; buffer should be empty.");
        end

        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT =====
module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
    reg __req_done = 1'b0;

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

    // Task to drain the buffer completely through legal handshakes
    task automatic drain_buffer();
        // Keep accepting while the DUT indicates a valid output
        while (o_valid) begin
            @(negedge i_clk);
            i_accepted <= 1'b1;
            @(negedge i_clk);
            i_accepted <= 1'b0;
        end
    endtask

    // Task to reset the DUT to a known empty state
    task automatic reset_dut();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        // Wait a few cycles for internal state to settle
        repeat(5) @(posedge i_clk);
        // Drain any remaining buffered entries
        drain_buffer();
        // Ensure all inputs are deasserted after draining
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to push a write request without accepting it (fill buffer)
    task automatic push_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, indicating request is visible
        while (!o_valid) @(negedge i_clk);
        // Deassert request, but do NOT assert i_accepted
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to accept the current output (pop from buffer)
    task automatic accept_output();
        @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to drive a write request and accept it immediately (direct path)
    task automatic drive_and_accept_write(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, then accept
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to drive a read request and accept it immediately
    task automatic drive_and_accept_read(
        input [31:0] addr
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, then accept
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Checker for output_from_buffer scenario
    task automatic check_output_from_buffer();
        logic [31:0]  addr1, addr2;
        logic [127:0] wdata1, wdata2;
        logic [15:0]  be1, be2;

        $display("Test: output_from_buffer");
        reset_dut();

        // First write request - push without accepting
        addr1  = 32'hA000_0000;
        wdata1 = 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        be1    = 16'h00FF;
        push_write_request(addr1, wdata1, be1);

        // Second write request - push without accepting (should be buffered)
        addr2  = 32'hB000_0000;
        wdata2 = 128'hF00D_FACE_FEED_F00D_0F0F_0F0F_0F0F_0F0F;
        be2    = 16'hFF00;
        push_write_request(addr2, wdata2, be2);

        // Now the buffer should have two entries.
        // The read pointer should point to the first request (addr1).
        @(negedge i_clk);
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_write expected 1, got %b", o_write); end
        end
        if (o_addr !== addr1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_addr expected 0x%h, got 0x%h", addr1, o_addr); end
        end
        if (o_wdata !== wdata1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_wdata expected 0x%h, got 0x%h", wdata1, o_wdata); end
        end
        if (o_be !== be1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_be expected 0x%h, got 0x%h", be1, o_be); end
        end

        // Pop the first request by asserting i_accepted
        accept_output();

        // Now the second request should be at the output
        @(negedge i_clk);
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_write expected 1, got %b", o_write); end
        end
        if (o_addr !== addr2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_addr expected 0x%h, got 0x%h", addr2, o_addr); end
        end
        if (o_wdata !== wdata2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_wdata expected 0x%h, got 0x%h", wdata2, o_wdata); end
        end
        if (o_be !== be2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_be expected 0x%h, got 0x%h", be2, o_be); end
        end

        // Pop the second request to drain the buffer
        accept_output();

        $display("  output_from_buffer PASSED");
    endtask

    // Checker for output_direct_write scenario
    task automatic check_output_direct_write();
        logic [31:0]  addr;
        logic [127:0] wdata;
        logic [15:0]  be;

        $display("Test: output_direct_write");
        reset_dut();

        // Drive a single write request (buffer should be empty)
        addr  = 32'hC000_0000;
        wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        be    = 16'h1234;
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);

        // At this point, buffer is empty, outputs should directly reflect inputs
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_write expected 1, got %b", o_write); end
        end
        if (o_addr !== addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_addr expected 0x%h, got 0x%h", addr, o_addr); end
        end
        if (o_wdata !== wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_wdata expected 0x%h, got 0x%h", wdata, o_wdata); end
        end
        if (o_be !== be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_be expected 0x%h, got 0x%h", be, o_be); end
        end

        // Accept the request
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);

        // Drain any remaining buffered entries to ensure clean state for next test
        drain_buffer();

        $display("  output_direct_write PASSED");
    endtask

    // Checker for output_direct_read scenario
    task automatic check_output_direct_read();
        logic [31:0] addr;

        $display("Test: output_direct_read");
        reset_dut();

        // Drive a single read request (buffer should be empty)
        addr = 32'hD000_0000;
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0;
        i_accepted <= 1'b0;
        @(negedge i_clk);

        // At this point, buffer is empty, outputs should directly reflect inputs
        // For read requests, o_write should be 0, o_addr should be addr, o_be should be all ones
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_write expected 0, got %b", o_write); end
        end
        if (o_addr !== addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_addr expected 0x%h, got 0x%h", addr, o_addr); end
        end
        if (o_be !== 16'hFFFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_be expected 0xFFFF, got 0x%h", o_be); end
        end

        // Accept the request
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);

        $display("  output_direct_read PASSED");
    endtask

    // Main test sequence
    initial begin
        i_clk = 1'b0;
        i_req = 1'b0;
        i_write = 1'b0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 1'b0;
        i_rdata = 128'h0;
        i_rdata_valid = 1'b0;

        // Wait for reset-like state
        repeat(5) @(posedge i_clk);

        // Run all tests
        check_output_from_buffer();
        check_output_direct_write();
        check_output_direct_read();

        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ACKNOWLEDGMENT_GENERATION =====
module tb_REQ_ACKNOWLEDGMENT_GENERATION;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted when write accepted directly (buffer empty)"); end
        end

        // Check o_valid is also asserted (request is valid on bus)
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_valid not asserted when write accepted directly"); end
        end

        // Deassert request and accepted
        @(negedge i_clk);
        i_req      = 0;
        i_write    = 0;
        i_accepted = 0;

        // Wait a cycle and ensure o_ack deasserts
        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not deasserted after request removed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack asserted before read data valid"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid"); end
        end

        // Check o_rdata matches i_rdata
        if (o_rdata !== i_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_rdata does not match i_rdata"); end
        end

        // Deassert rdata_valid
        @(negedge i_clk);
        i_rdata_valid = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not deasserted after rdata_valid removed"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack asserted when write not accepted (buffer not empty)"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted when buffered write popped (owed ack)"); end
        end

        // Check that o_valid is also asserted (buffered request is now on bus)
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_valid not asserted when buffered write popped"); end
        end

        // Verify output data matches the first buffered write
        if (o_wdata !== 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_wdata mismatch"); end
        end
        if (o_addr !== 32'h3000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_addr mismatch"); end
        end
        if (o_be !== 16'hFFFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_be mismatch"); end
        end
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_write not high for write"); end
        end

        // Deassert accepted
        @(negedge i_clk);
        i_accepted = 0;

        @(posedge i_clk);
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not deasserted after pop complete"); end
        end

        $display("test_ack_owed_pop PASSED");
    endtask

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;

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

    // Task to reset DUT to a known state
    task automatic reset_dut();
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;
        repeat(4) @(posedge i_clk);
    endtask

    // Task to perform a read request and check data forwarding
    task automatic check_read_data_forwarding(
        input [31:0]  addr,
        input [127:0] expected_rdata,
        input string  scenario_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = addr;
        i_be    = 16'hFFFF; // All bytes enabled (not critical for read)
        i_wdata = 128'h0;

        // Wait for o_valid to be asserted (request accepted by bus)
        @(posedge i_clk);
        i_req = 0;
        // Wait until DUT asserts o_valid (request forwarded to bus)
        while (!o_valid) @(posedge i_clk);

        // Bus accepts the request
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        i_accepted = 0;

        // Now DUT should be waiting for read data (busy_reading_r / wait_rdata_valid_r)
        // Provide read data after some cycles
        repeat(2) @(posedge i_clk);

        @(negedge i_clk);
        i_rdata       = expected_rdata;
        i_rdata_valid = 1;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Check that o_rdata matches expected data when o_ack is asserted
        // According to spec, o_ack indicates successful completion of read
        // and o_rdata should be valid at that time.
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", scenario_name); end
        end

        if (o_rdata !== expected_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   scenario_name, expected_rdata, o_rdata); end
        end

        // Ensure o_valid is deasserted after completion (or at least not stuck)
        @(posedge i_clk);
        // After ack, DUT should return to idle (o_valid low, unless another request pending)
        // We don't strictly require o_valid low immediately, but for a single read it should go low.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_valid not deasserted after read completion", scenario_name); end
        end

        $display("PASS: [REQ_READ_DATA_FORWARDING] %s", scenario_name);
    endtask

    // Main test sequence
    initial begin
        reset_dut();

        // Scenario 1: valid_zero_read_data
        check_read_data_forwarding(32'hA000_0000, 128'h0, "valid_zero_read_data");

        // Scenario 2: valid_nonzero_read_data
        check_read_data_forwarding(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_1234, "valid_nonzero_read_data");

        // Additional corner: all ones
        check_read_data_forwarding(32'hC000_0000, {128{1'b1}}, "valid_all_ones_read_data");

        // Additional corner: alternating bits
        check_read_data_forwarding(32'hD000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, "valid_alternating_read_data");

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT();
    tb_REQ_ACKNOWLEDGMENT_GENERATION u_REQ_ACKNOWLEDGMENT_GENERATION();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();

    initial begin
        wait (u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.__req_done && u_REQ_ACKNOWLEDGMENT_GENERATION.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
