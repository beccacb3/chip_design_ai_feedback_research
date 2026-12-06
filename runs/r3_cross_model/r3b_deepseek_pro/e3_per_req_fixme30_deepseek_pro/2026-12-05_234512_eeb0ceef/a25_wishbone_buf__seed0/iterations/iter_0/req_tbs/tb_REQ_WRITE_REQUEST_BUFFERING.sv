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
    logic [1:0]  expected_used;   // 0, 1, or 2
    logic        expected_wp;     // write pointer (0 or 1)
    logic        expected_rp;     // read pointer (0 or 1)
    logic        expected_ack_owed;
    logic        expected_busy_reading;
    logic        expected_wait_rdata_valid;

    // Helper to reset expected state
    task reset_expected();
        expected_used = 2'd0;
        expected_wp   = 1'b0;
        expected_rp   = 1'b0;
        expected_ack_owed = 1'b0;
        expected_busy_reading = 1'b0;
        expected_wait_rdata_valid = 1'b0;
        expected_buf[0] = '{write: 1'b0, wdata: 128'd0, be: 16'd0, addr: 32'd0};
        expected_buf[1] = '{write: 1'b0, wdata: 128'd0, be: 16'd0, addr: 32'd0};
    endtask

    // Drive inputs to idle state
    task drive_idle();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'd0;
        i_be    <= 16'd0;
        i_addr  <= 32'd0;
        i_accepted <= 1'b0;
        i_rdata <= 128'd0;
        i_rdata_valid <= 1'b0;
    endtask

    // Apply reset sequence: drive idle for a few cycles
    task apply_reset();
        drive_idle();
        repeat(4) @(posedge i_clk);
        reset_expected();
    endtask

    // Check DUT outputs against expected model
    task check_outputs();
        // o_valid: should be 1 when buffer not empty or busy reading
        logic exp_valid;
        exp_valid = (expected_used > 0) || expected_busy_reading;
        if (o_valid !== exp_valid) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid mismatch. Expected %b, got %b", exp_valid, o_valid);
        end

        // o_write, o_wdata, o_be, o_addr
        if (expected_used > 0) begin
            // Outputs should reflect buffer entry at read pointer
            if (o_write !== expected_buf[expected_rp].write) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch. Expected %b, got %b", expected_buf[expected_rp].write, o_write);
            end
            if (o_wdata !== expected_buf[expected_rp].wdata) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch. Expected %h, got %h", expected_buf[expected_rp].wdata, o_wdata);
            end
            if (o_be !== expected_buf[expected_rp].be) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch. Expected %h, got %h", expected_buf[expected_rp].be, o_be);
            end
            if (o_addr !== expected_buf[expected_rp].addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch. Expected %h, got %h", expected_buf[expected_rp].addr, o_addr);
            end
        end else begin
            // Buffer empty: outputs should mirror inputs
            if (o_write !== i_write) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch (empty buffer). Expected %b, got %b", i_write, o_write);
            end
            if (o_wdata !== i_wdata) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch (empty buffer). Expected %h, got %h", i_wdata, o_wdata);
            end
            if (o_be !== i_be) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch (empty buffer). Expected %h, got %h", i_be, o_be);
            end
            if (o_addr !== i_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch (empty buffer). Expected %h, got %h", i_addr, o_addr);
            end
        end
    endtask

    // Wait for a specific number of clock cycles
    task wait_cycles(int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Drive a write request and update expected model
    task drive_write_request(logic [127:0] wdata, logic [15:0] be, logic [31:0] addr);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_wdata <= wdata;
        i_be    <= be;
        i_addr  <= addr;
        i_accepted <= 1'b0;
        i_rdata_valid <= 1'b0;

        // Determine if push will happen: buffer not full (used < 2) and not busy reading
        if (expected_used < 2 && !expected_busy_reading) begin
            // Push into buffer
            expected_buf[expected_wp].write = 1'b1;
            expected_buf[expected_wp].wdata = wdata;
            expected_buf[expected_wp].be    = be;
            expected_buf[expected_wp].addr  = addr;
            expected_wp <= ~expected_wp;
            expected_used <= expected_used + 1;
        end else begin
            // Request cannot be buffered; expected state unchanged
        end
    endtask

    // Drive a read request and update expected model
    task drive_read_request(logic [31:0] addr);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_wdata <= 128'd0;
        i_be    <= 16'd0;
        i_addr  <= addr;
        i_accepted <= 1'b0;
        i_rdata_valid <= 1'b0;

        // Read requests are buffered if buffer has space and not busy reading
        if (expected_used < 2 && !expected_busy_reading) begin
            expected_buf[expected_wp].write = 1'b0;
            expected_buf[expected_wp].wdata = 128'd0;
            expected_buf[expected_wp].be    = 16'd0;
            expected_buf[expected_wp].addr  = addr;
            expected_wp <= ~expected_wp;
            expected_used <= expected_used + 1;
        end
    endtask

    // Apply i_accepted and update expected model (pop from buffer)
    task apply_accepted();
        i_accepted <= 1'b1;
        // If buffer not empty, pop will occur
        if (expected_used > 0) begin
            expected_rp <= ~expected_rp;
            expected_used <= expected_used - 1;
            // If popped entry was a read, set busy_reading
            if (expected_buf[expected_rp].write == 1'b0) begin
                expected_busy_reading <= 1'b1;
                expected_wait_rdata_valid <= 1'b1;
            end
        end
    endtask

    // Apply i_rdata_valid and update expected model (complete read)
    task apply_rdata_valid(logic [127:0] rdata);
        i_rdata <= rdata;
        i_rdata_valid <= 1'b1;
        if (expected_wait_rdata_valid) begin
            expected_busy_reading <= 1'b0;
            expected_wait_rdata_valid <= 1'b0;
        end
    endtask

    // Test: write_request_with_buffer_space
    task test_write_request_with_buffer_space();
        $display("Running test_write_request_with_buffer_space...");
        apply_reset();

        // Drive a write request when buffer is empty
        @(negedge i_clk);
        drive_write_request(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_1111_2222, 16'hFFFF, 32'h1000_0000);
        @(posedge i_clk);
        check_outputs();
        // o_ack should be 1 because request was buffered
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: o_ack expected 1, got %b", o_ack);
        end
        // Buffer should now have 1 entry
        if (expected_used != 2'd1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space: expected_used mismatch");
        end

        drive_idle();
        @(posedge i_clk);
        check_outputs();
    endtask

    // Test: write_request_buffer_one_slot (fill the one remaining slot)
    task test_write_request_buffer_one_slot();
        $display("Running test_write_request_buffer_one_slot...");
        apply_reset();

        // First write request fills slot 0
        @(negedge i_clk);
        drive_write_request(128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'h00FF, 32'h2000_0000);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot: first o_ack expected 1");
        end
        drive_idle();
        @(posedge i_clk);

        // Second write request fills slot 1 (buffer becomes full)
        @(negedge i_clk);
        drive_write_request(128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFF00, 32'h3000_0000);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot: second o_ack expected 1");
        end
        if (expected_used != 2'd2) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot: buffer should be full");
        end
        drive_idle();
        @(posedge i_clk);
        check_outputs();
    endtask

    // Test: write_request_buffer_full (attempt write when buffer full)
    task test_write_request_buffer_full();
        $display("Running test_write_request_buffer_full...");
        apply_reset();

        // Fill buffer with two writes
        @(negedge i_clk);
        drive_write_request(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h4000_0000);
        @(posedge i_clk);
        drive_idle();
        @(posedge i_clk);

        @(negedge i_clk);
        drive_write_request(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'h5000_0000);
        @(posedge i_clk);
        drive_idle();
        @(posedge i_clk);

        // Now buffer is full. Third write should NOT be buffered.
        @(negedge i_clk);
        drive_write_request(128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF, 32'h6000_0000);
        @(posedge i_clk);
        // o_ack should be 0 because request not accepted
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: o_ack expected 0 when buffer full");
        end
        // Buffer used should remain 2
        if (expected_used != 2'd2) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full: buffer used count should remain 2");
        end
        drive_idle();
        @(posedge i_clk);
        check_outputs();
    endtask

    // Test: buffered_read_request
    task test_buffered_read_request();
        $display("Running test_buffered_read_request...");
        apply_reset();

        // Drive a read request
        @(negedge i_clk);
        drive_read_request(32'h7000_0000);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: o_ack expected 1");
        end
        if (expected_used != 2'd1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: buffer should have 1 entry");
        end
        // Check that buffered entry is a read (write=0)
        if (expected_buf[0].write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: buffered entry should be read");
        end
        drive_idle();
        @(posedge i_clk);
        check_outputs();

        // Now pop the read request by asserting i_accepted
        @(negedge i_clk);
        apply_accepted();
        @(posedge i_clk);
        // busy_reading should be set
        if (expected_busy_reading !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: busy_reading not set after pop");
        end
        drive_idle();
        @(posedge i_clk);

        // Complete read with rdata_valid
        @(negedge i_clk);
        apply_rdata_valid(128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE);
        @(posedge i_clk);
        if (expected_busy_reading !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request: busy_reading not cleared");
        end
        drive_idle();
        @(posedge i_clk);
        check_outputs();
    endtask

    // Test: buffered_write_request (verify write request fields stored correctly)
    task test_buffered_write_request();
        $display("Running test_buffered_write_request...");
        apply_reset();

        // Drive a write request
        @(negedge i_clk);
        drive_write_request(128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321, 16'hA5A5, 32'h8000_0000);
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_ack expected 1");
        end
        drive_idle();
        @(posedge i_clk);

        // Check that outputs reflect buffered entry
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_write should be 1");
        end
        if (o_wdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_wdata mismatch");
        end
        if (o_be !== 16'hA5A5) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_be mismatch");
        end
        if (o_addr !== 32'h8000_0000) begin
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request: o_addr mismatch");
        end

        // Pop the write request
        @(negedge i_clk);
        apply_accepted();
        @(posedge i_clk);
        drive_idle();
        @(posedge i_clk);
        check_outputs();
    endtask

    // Main test sequence
    initial begin
        i_clk = 1'b0;
        drive_idle();
        reset_expected();

        // Run all tests
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();

        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

endmodule
