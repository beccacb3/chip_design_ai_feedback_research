module tb_REQ_BUFFER_POP_FORWARDING;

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

    // Task to apply idle state (all inputs deasserted)
    task automatic idle_cycle();
        i_req       <= 1'b0;
        i_write     <= 1'b0;
        i_wdata     <= 128'h0;
        i_be        <= 16'h0;
        i_addr      <= 32'h0;
        i_accepted  <= 1'b0;
        i_rdata     <= 128'h0;
        i_rdata_valid <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to drive a write request for one cycle
    task automatic drive_write(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        @(posedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
    endtask

    // Task to drive a read request for one cycle
    task automatic drive_read(
        input [31:0] addr
    );
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        @(posedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
    endtask

    // Task to wait for o_valid to be asserted, with timeout
    task automatic wait_valid();
        int timeout = 100;
        while (!o_valid && timeout > 0) begin
            @(posedge i_clk);
            timeout--;
        end
        if (timeout == 0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Timeout waiting for o_valid");
    endtask

    // Task to accept a transaction and check o_valid in the same cycle
    // Returns the value of o_valid sampled during the acceptance cycle
    task automatic accept_and_check_valid(
        output logic valid_during_accept
    );
        i_accepted <= 1'b1;
        @(negedge i_clk);  // sample at negedge to avoid races
        valid_during_accept = o_valid;
        @(posedge i_clk);
        i_accepted <= 1'b0;
    endtask

    // Task to accept a transaction (simple version, no sampling)
    task automatic accept_transaction();
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
    endtask

    // Task to provide read data for one cycle
    task automatic provide_rdata(
        input [127:0] rdata
    );
        i_rdata       <= rdata;
        i_rdata_valid <= 1'b1;
        @(posedge i_clk);
        i_rdata_valid <= 1'b0;
        i_rdata       <= 128'h0;
    endtask

    // Main test sequence
    initial begin
        logic valid_sampled;

        // Initialize all inputs
        i_clk        = 1'b0;
        i_req        = 1'b0;
        i_write      = 1'b0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 1'b0;
        i_rdata      = 128'h0;
        i_rdata_valid = 1'b0;

        // Apply idle cycles to ensure DUT is in known state
        repeat(5) idle_cycle();

        // =============================================
        // Test: pop_buffered_request
        // Buffer one write, accept it, verify buffer empties
        // =============================================
        $display("=== Test: pop_buffered_request ===");

        // Drive a single write request
        drive_write(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD, 16'hFFFF);

        // Wait for the buffered request to appear on the bus outputs
        wait_valid();

        // Verify the outputs reflect the buffered write
        if (o_write !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Expected o_write=1 for buffered write");
        if (o_addr !== 32'hA000_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Address mismatch on buffered write");
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Write data mismatch on buffered write");
        if (o_be !== 16'hFFFF)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Byte enable mismatch on buffered write");

        // Accept the transaction and sample o_valid during the acceptance cycle
        accept_and_check_valid(valid_sampled);

        // After popping the only entry, o_valid should be 0 in the same cycle
        // (combinational output reflects empty buffer immediately)
        if (valid_sampled !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 during acceptance cycle when buffer becomes empty");

        // Verify o_valid remains 0 after acceptance
        @(posedge i_clk);
        if (o_valid !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain 0 after popping the only buffered entry");

        idle_cycle();

        // =============================================
        // Test: pop_with_multiple_buffered
        // Buffer two writes, pop first, verify second forwards
        // =============================================
        $display("=== Test: pop_with_multiple_buffered ===");

        // Drive first write
        drive_write(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        // Drive second write (should be buffered behind the first)
        drive_write(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_9999_0000, 16'hFF00);

        // First buffered entry should appear on bus
        wait_valid();
        if (o_write !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First buffered entry: expected o_write=1");
        if (o_addr !== 32'hB000_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First buffered entry: address mismatch");
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First buffered entry: wdata mismatch");
        if (o_be !== 16'h00FF)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First buffered entry: be mismatch");

        // Accept the first transaction (pop it)
        accept_and_check_valid(valid_sampled);
        // Buffer still has one entry, so o_valid should remain 1 during acceptance
        if (valid_sampled !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 during acceptance when buffer still has entries");

        // After pop, the second buffered entry should be forwarded to outputs
        @(posedge i_clk);
        if (o_valid !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 after popping first entry (second entry forwarded)");
        if (o_write !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second buffered entry: expected o_write=1");
        if (o_addr !== 32'hC000_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second buffered entry: address mismatch");
        if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_9999_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second buffered entry: wdata mismatch");
        if (o_be !== 16'hFF00)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second buffered entry: be mismatch");

        // Accept the second transaction (pop it, buffer becomes empty)
        accept_and_check_valid(valid_sampled);
        if (valid_sampled !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 during acceptance when last entry popped");

        @(posedge i_clk);
        if (o_valid !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain 0 after popping all entries");

        idle_cycle();

        // =============================================
        // Test: pop_with_read_interleaved
        // Buffer a write, issue a read, complete read, verify
        // buffered write still forwards correctly
        // =============================================
        $display("=== Test: pop_with_read_interleaved ===");

        // Buffer a write
        drive_write(32'hD000_0000, 128'hDEAD_BEEF_0000_0000_0000_0000_0000_0001, 16'hFFFF);

        // Issue a read request (handled directly, not buffered)
        drive_read(32'hE000_0000);

        // Wait for read to appear on bus
        wait_valid();
        if (o_write !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Expected o_write=0 for read request");
        if (o_addr !== 32'hE000_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Read address mismatch");

        // Accept the read
        accept_transaction();
        // Provide read data
        provide_rdata(128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321);
        // Check that read data is output
        @(posedge i_clk);
        if (o_rdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Read data mismatch");

        // After read completion, the buffered write should appear on bus
        wait_valid();
        if (o_write !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After read, expected buffered write to appear");
        if (o_addr !== 32'hD000_0000)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffered write address mismatch after read");
        if (o_wdata !== 128'hDEAD_BEEF_0000_0000_0000_0000_0000_0001)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffered write data mismatch after read");

        // Pop the write
        accept_and_check_valid(valid_sampled);
        if (valid_sampled !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 when popping write after read completion");

        @(posedge i_clk);
        if (o_valid !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain 0 after popping write following read");

        idle_cycle();

        // =============================================
        // Test: pop_with_simultaneous_push
        // While one entry is on the bus, push a new write and
        // accept the current one in the same cycle
        // =============================================
        $display("=== Test: pop_with_simultaneous_push ===");

        // Buffer one write
        drive_write(32'hF000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF);
        wait_valid();

        // Simultaneously: drive a new write request (push) and accept the current one (pop)
        i_req      <= 1'b1;
        i_write    <= 1'b1;
        i_addr     <= 32'hF000_0004;
        i_wdata    <= 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB;
        i_be       <= 16'h00FF;
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_req      <= 1'b0;
        i_write    <= 1'b0;
        i_accepted <= 1'b0;

        // After simultaneous push/pop, the new entry should be on the bus
        @(posedge i_clk);
        if (o_valid !== 1'b1)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After simultaneous push/pop, o_valid should be 1");
        if (o_addr !== 32'hF000_0004)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After simultaneous push/pop, address mismatch");
        if (o_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After simultaneous push/pop, wdata mismatch");
        if (o_be !== 16'h00FF)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After simultaneous push/pop, be mismatch");

        // Pop the remaining write
        accept_and_check_valid(valid_sampled);
        if (valid_sampled !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 when popping last entry after simultaneous push/pop");

        @(posedge i_clk);
        if (o_valid !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should remain 0 after popping second write");

        idle_cycle();

        // =============================================
        // Test: pop_empty_buffer_no_effect
        // Verify that accepting when buffer is empty does not
        // cause underflow or spurious o_valid assertion
        // =============================================
        $display("=== Test: pop_empty_buffer_no_effect ===");

        // Buffer is empty from previous idle. Assert i_accepted.
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;

        // o_valid should remain 0
        @(posedge i_clk);
        if (o_valid !== 1'b0)
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 when accepting with empty buffer");

        idle_cycle();

        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        $finish;
    end

endmodule
