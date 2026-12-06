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

    // Task to drive a read request on the input interface
    task automatic drive_read_request(
        input [31:0] addr
    );
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to clear input request signals
    task automatic clear_input_request();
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
        if (o_ack !== 1'b1) begin
            // It might take a cycle; wait one more
            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First write request was not acknowledged (buffered).");
            end
        end
        // Clear input request after it's been accepted
        clear_input_request();
        @(posedge i_clk);

        // Now the buffer should have 1 entry (used count = 1).
        // The DUT should present this buffered request on the output
        // (o_valid should be high, o_write=1, o_addr, o_wdata, o_be
        // matching the first request).
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not asserted after buffering first write.");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for buffered write.");
        end
        if (o_addr !== 32'hA000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for first buffered write.");
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for first buffered write.");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for first buffered write.");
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

        @(posedge i_clk);
        // At this edge, the DUT should:
        // - Accept the new write request (push) -> o_ack should be high
        // - Pop the first request because i_accepted was high
        // The buffer used count should remain 1.
        // Check o_ack for the new request
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second write request not acknowledged during simultaneous push/pop.");
        end

        // After this cycle, the first request is popped, second is pushed.
        // The output should now reflect the second request (since buffer
        // is not empty, it presents the next entry).
        // Wait one cycle for outputs to update if needed, but they should
        // be valid on the next posedge after the simultaneous operation.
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
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for second buffered write after simultaneous push/pop.");
        end
        if (o_addr !== 32'hB000_0000) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for second buffered write after simultaneous push/pop.");
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for second buffered write after simultaneous push/pop.");
        end
        if (o_be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for second buffered write after simultaneous push/pop.");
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
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not deasserted after popping the last entry; buffer should be empty.");
        end

        // Additional corner: simultaneous push/pop with read request?
        // The specification mentions write buffering; read requests are
        // handled directly. However, the simultaneous push/pop scenario
        // is defined for write requests. We'll also test a scenario where
        // a read request arrives while a buffered write is popped.
        // This is not strictly a push/pop of writes, but we can verify
        // that the buffer count remains unchanged if a read is accepted
        // while a write is popped? Actually, reads are not buffered, so
        // they don't affect wbuf_used_r. The requirement specifically
        // targets simultaneous push and pop of buffered write requests.
        // We have covered that.

        // Test simultaneous push/pop when buffer is initially empty?
        // That cannot happen because pop requires buffer not empty.
        // So the above test is sufficient.

        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        $finish;
    end

endmodule
