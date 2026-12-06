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

    // Expected state tracking
    typedef struct {
        logic [127:0] wdata;
        logic [15:0]  be;
        logic [31:0]  addr;
        logic         write;
    } wb_entry_t;

    wb_entry_t expected_buffer[2];
    logic [1:0] expected_used;
    logic [0:0] expected_rp;
    logic [0:0] expected_wp;
    logic       expected_ack_owed;
    logic       expected_busy_reading;
    logic       expected_wait_rdata_valid;

    // Task to initialize expected state
    task automatic init_expected_state();
        expected_used = 2'b00;
        expected_rp = 1'b0;
        expected_wp = 1'b0;
        expected_ack_owed = 1'b0;
        expected_busy_reading = 1'b0;
        expected_wait_rdata_valid = 1'b0;
        expected_buffer[0].wdata = '0;
        expected_buffer[0].be = '0;
        expected_buffer[0].addr = '0;
        expected_buffer[0].write = 1'b0;
        expected_buffer[1].wdata = '0;
        expected_buffer[1].be = '0;
        expected_buffer[1].addr = '0;
        expected_buffer[1].write = 1'b0;
    endtask

    // Task to reset DUT and expected state
    task automatic do_reset();
        i_req <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= '0;
        i_be <= '0;
        i_addr <= '0;
        i_accepted <= 1'b0;
        i_rdata <= '0;
        i_rdata_valid <= 1'b0;
        init_expected_state();
        // Apply reset through a sequence of non-request cycles
        // The DUT has no explicit reset, so we drive inactive inputs
        // and wait for internal state to settle.
        repeat(5) @(posedge i_clk);
    endtask

    // Task to perform a write request and buffer it
    task automatic do_write_req(
        input [127:0] wdata,
        input [15:0]  be,
        input [31:0]  addr
    );
        i_req <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= wdata;
        i_be <= be;
        i_addr <= addr;
        i_accepted <= 1'b0;
        i_rdata_valid <= 1'b0;
        @(posedge i_clk);
        i_req <= 1'b0;
        i_write <= 1'b0;
        // Update expected state: buffer the write request
        if (expected_used < 2) begin
            expected_buffer[expected_wp].wdata = wdata;
            expected_buffer[expected_wp].be = be;
            expected_buffer[expected_wp].addr = addr;
            expected_buffer[expected_wp].write = 1'b1;
            expected_wp = expected_wp + 1'b1;
            expected_used = expected_used + 2'b01;
        end else begin
            // Buffer full, ack owed
            expected_ack_owed = 1'b1;
        end
    endtask

    // Task to accept current output and pop from buffer
    task automatic accept_and_pop();
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
        // Update expected state: pop from buffer
        if (expected_used > 0) begin
            expected_rp = expected_rp + 1'b1;
            expected_used = expected_used - 2'b01;
        end
        if (expected_ack_owed && expected_used < 2) begin
            expected_ack_owed = 1'b0;
        end
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_outputs();
        if (expected_used > 0) begin
            // Buffer not empty, outputs should reflect buffered entry at read pointer
            if (o_wdata !== expected_buffer[expected_rp].wdata) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h",
                       expected_buffer[expected_rp].wdata, o_wdata);
            end
            if (o_be !== expected_buffer[expected_rp].be) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h",
                       expected_buffer[expected_rp].be, o_be);
            end
            if (o_addr !== expected_buffer[expected_rp].addr) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h",
                       expected_buffer[expected_rp].addr, o_addr);
            end
            if (o_write !== expected_buffer[expected_rp].write) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %b, got %b",
                       expected_buffer[expected_rp].write, o_write);
            end
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 when buffer not empty");
            end
        end else begin
            // Buffer empty, outputs should reflect inputs
            if (o_wdata !== i_wdata) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata should match i_wdata when buffer empty");
            end
            if (o_be !== i_be) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be should match i_be when buffer empty");
            end
            if (o_addr !== i_addr) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr should match i_addr when buffer empty");
            end
            if (o_write !== i_write) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write should match i_write when buffer empty");
            end
        end
    endtask

    // Main test sequence
    initial begin
        i_clk = 1'b0;
        do_reset();

        // ------------------------------------------------------------
        // Scenario 1: pop_buffered_request
        // Buffer a single write request, then accept it and verify pop
        // ------------------------------------------------------------
        $display("Test: pop_buffered_request");
        do_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111,
                     16'hFFFF,
                     32'hDEAD_BEEF);
        // Wait for output to become valid
        @(posedge i_clk);
        check_outputs();
        // Accept the output
        accept_and_pop();
        @(posedge i_clk);
        // After pop, buffer should be empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should be empty after pop, used=%0d", expected_used);
        end
        // Check that o_valid is deasserted when buffer empty and no new request
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 when buffer empty");
        end

        // ------------------------------------------------------------
        // Scenario 2: pop_with_multiple_buffered
        // Buffer two write requests, then pop them in FIFO order
        // ------------------------------------------------------------
        $display("Test: pop_with_multiple_buffered");
        do_reset();

        // First write request
        do_write_req(128'h1111_1111_1111_1111_1111_1111_1111_1111,
                     16'h00FF,
                     32'h1000_0000);
        @(posedge i_clk);
        check_outputs();

        // Second write request (should be buffered)
        do_write_req(128'h2222_2222_2222_2222_2222_2222_2222_2222,
                     16'hFF00,
                     32'h2000_0000);
        @(posedge i_clk);
        // Buffer should now have 2 entries
        if (expected_used !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should have 2 entries, used=%0d", expected_used);
        end
        // Output should reflect first buffered entry (FIFO order)
        check_outputs();

        // Accept first entry (pop)
        accept_and_pop();
        @(posedge i_clk);
        // After first pop, buffer should have 1 entry
        if (expected_used !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should have 1 entry after first pop, used=%0d", expected_used);
        end
        // Output should now reflect second buffered entry
        check_outputs();

        // Accept second entry (pop)
        accept_and_pop();
        @(posedge i_clk);
        // After second pop, buffer should be empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should be empty after second pop, used=%0d", expected_used);
        end
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after all entries popped");
        end

        // ------------------------------------------------------------
        // Additional corner: pop with ack_owed scenario
        // Fill buffer, attempt third write (ack owed), then pop and verify
        // ------------------------------------------------------------
        $display("Test: pop_with_ack_owed");
        do_reset();

        // Fill buffer with two writes
        do_write_req(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA,
                     16'h0001,
                     32'h4000_0000);
        @(posedge i_clk);
        do_write_req(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB,
                     16'h0002,
                     32'h4000_0004);
        @(posedge i_clk);
        // Buffer full, attempt third write
        do_write_req(128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC,
                     16'h0004,
                     32'h4000_0008);
        @(posedge i_clk);
        // ack_owed should be set
        // Now pop first entry
        accept_and_pop();
        @(posedge i_clk);
        // After pop, buffer should have 1 entry, and the third write should now be buffered
        // because ack_owed was set and space became available
        // Expected state: the third write gets buffered at the next available slot
        // Update expected state manually for this corner case
        // After pop, rp advances, used becomes 1. The ack_owed write should be pushed.
        // expected_wp is currently at 0 (since it wrapped after 2 writes: 0->1->0)
        // Actually: after two writes, wp=0, rp=0, used=2.
        // Pop: rp becomes 1, used=1.
        // ack_owed causes push: buffer[0] gets third write, wp becomes 1, used=2.
        // Let's recalculate expected state:
        expected_buffer[0].wdata = 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC;
        expected_buffer[0].be = 16'h0004;
        expected_buffer[0].addr = 32'h4000_0008;
        expected_buffer[0].write = 1'b1;
        expected_wp = 1'b1;
        expected_used = 2'b10;
        expected_ack_owed = 1'b0;
        expected_rp = 1'b1;
        // Output should reflect entry at rp=1 (second write)
        check_outputs();

        // Pop second entry
        accept_and_pop();
        @(posedge i_clk);
        // After pop, rp becomes 0, used=1
        expected_rp = 1'b0;
        expected_used = 2'b01;
        // Output should reflect entry at rp=0 (third write)
        check_outputs();

        // Pop third entry
        accept_and_pop();
        @(posedge i_clk);
        expected_used = 2'b00;
        expected_rp = 1'b1;
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after all entries popped in ack_owed test");
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        $finish;
    end

endmodule
