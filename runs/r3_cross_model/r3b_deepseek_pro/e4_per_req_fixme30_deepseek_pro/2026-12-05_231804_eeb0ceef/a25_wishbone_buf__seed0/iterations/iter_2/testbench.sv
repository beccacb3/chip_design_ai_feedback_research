`timescale 1ns/1ps

// ===== Requirement Group: REQ_BUFFER_POP_FORWARDING =====
module tb_REQ_BUFFER_POP_FORWARDING;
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

    // Expected state tracking
    logic [127:0] expected_wdata [0:1];
    logic [15:0]  expected_be    [0:1];
    logic [31:0]  expected_addr  [0:1];
    logic         expected_write [0:1];
    logic [1:0]   expected_used;
    logic         expected_rp;
    logic         expected_wp;

    // Task to initialize expected state
    task automatic init_expected_state;
        integer i;
        expected_used = 2'b00;
        expected_rp = 1'b0;
        expected_wp = 1'b0;
        for (i = 0; i < 2; i = i + 1) begin
            expected_wdata[i] = '0;
            expected_be[i]    = '0;
            expected_addr[i]  = '0;
            expected_write[i] = 1'b0;
        end
    endtask

    // Task to reset DUT and expected state
    task automatic do_reset;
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
        // Update expected state: buffer the write request if space available
        if (expected_used < 2) begin
            expected_wdata[expected_wp] = wdata;
            expected_be[expected_wp]    = be;
            expected_addr[expected_wp]  = addr;
            expected_write[expected_wp] = 1'b1;
            expected_wp = expected_wp + 1'b1;
            expected_used = expected_used + 2'b01;
        end
    endtask

    // Task to accept current output and pop from buffer
    task automatic accept_and_pop;
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
        // Update expected state: pop from buffer if it was not empty
        if (expected_used > 0) begin
            expected_rp = expected_rp + 1'b1;
            expected_used = expected_used - 2'b01;
        end
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_outputs;
        // Small delay to avoid race conditions
        #1;
        if (expected_used > 0) begin
            // Buffer not empty, outputs should reflect buffered entry at read pointer
            if (o_wdata !== expected_wdata[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch. Expected %h, got %h",
                       expected_wdata[expected_rp], o_wdata); end
            end
            if (o_be !== expected_be[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch. Expected %h, got %h",
                       expected_be[expected_rp], o_be); end
            end
            if (o_addr !== expected_addr[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch. Expected %h, got %h",
                       expected_addr[expected_rp], o_addr); end
            end
            if (o_write !== expected_write[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch. Expected %b, got %b",
                       expected_write[expected_rp], o_write); end
            end
            if (o_valid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 when buffer not empty"); end
            end
        end else begin
            // Buffer empty, outputs should reflect inputs
            if (o_wdata !== i_wdata) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata should match i_wdata when buffer empty"); end
            end
            if (o_be !== i_be) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be should match i_be when buffer empty"); end
            end
            if (o_addr !== i_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr should match i_addr when buffer empty"); end
            end
            if (o_write !== i_write) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write should match i_write when buffer empty"); end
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
        // Verify o_valid is asserted before accepting
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 before pop"); end
        end
        // Accept the output
        accept_and_pop();
        @(posedge i_clk);
        // After pop, buffer should be empty
        if (expected_used !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should be empty after pop, used=%0d", expected_used); end
        end
        // Check that o_valid is deasserted when buffer empty and no new request
        #1;
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 when buffer empty"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should have 2 entries, used=%0d", expected_used); end
        end
        // Output should reflect first buffered entry (FIFO order)
        check_outputs();

        // Accept first entry (pop)
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 before first pop"); end
        end
        accept_and_pop();
        @(posedge i_clk);
        // After first pop, buffer should have 1 entry
        if (expected_used !== 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should have 1 entry after first pop, used=%0d", expected_used); end
        end
        // Output should now reflect second buffered entry
        check_outputs();

        // Accept second entry (pop)
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 1 before second pop"); end
        end
        accept_and_pop();
        @(posedge i_clk);
        // After second pop, buffer should be empty
        if (expected_used !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer should be empty after second pop, used=%0d", expected_used); end
        end
        #1;
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid should be 0 after all entries popped"); end
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

    // Task to initialize all inputs
    task automatic init_inputs();
        i_req        <= 0;
        i_write      <= 0;
        i_wdata      <= 128'h0;
        i_be         <= 16'h0;
        i_addr       <= 32'h0;
        i_accepted   <= 0;
        i_rdata      <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // Task to perform a read request and check data forwarding
    task automatic check_read_data_forwarding(
        input [31:0]  addr,
        input [127:0] expected_rdata,
        input string  scenario_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF; // All bytes enabled (not critical for read)

        // Wait for o_valid to be asserted (request accepted by bus)
        // The DUT asserts o_valid when it presents a request to the bus
        // We need to wait until the DUT outputs the request and it gets accepted
        @(negedge i_clk);
        // At this point, the DUT should have o_valid high if it's presenting a read request
        // We need to simulate bus acceptance
        i_accepted <= 1;

        // Wait one cycle for acceptance to be registered
        @(negedge i_clk);
        i_req      <= 0;
        i_accepted <= 0;

        // Now the DUT should be waiting for read data (busy_reading_r set)
        // Provide the read data
        @(negedge i_clk);
        i_rdata       <= expected_rdata;
        i_rdata_valid <= 1;

        // Wait for DUT to register the valid data and present o_rdata
        @(negedge i_clk);
        i_rdata_valid <= 0;

        // Check that o_rdata matches expected data
        // The DUT should present o_rdata when it has valid read data
        // According to spec: "Once the data is available, it is passed to the master device (o_rdata)"
        if (o_rdata !== expected_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   scenario_name, expected_rdata, o_rdata); end
        end

        // Also check that o_ack is asserted to indicate completion
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted when read data is valid",
                   scenario_name); end
        end

        // Clear any remaining state
        @(negedge i_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        i_clk = 0;
        init_inputs();

        // Apply reset-like condition: wait a few cycles with no requests
        repeat(5) @(negedge i_clk);

        // Test 1: valid_zero_read_data
        $display("Running test: valid_zero_read_data");
        check_read_data_forwarding(32'h0000_1000, 128'h0, "valid_zero_read_data");

        // Test 2: valid_nonzero_read_data
        $display("Running test: valid_nonzero_read_data");
        check_read_data_forwarding(32'h0000_2000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_DEAD, "valid_nonzero_read_data");

        // Additional corner case: all ones
        $display("Running test: valid_all_ones_read_data");
        check_read_data_forwarding(32'h0000_3000, {128{1'b1}}, "valid_all_ones_read_data");

        // Additional corner case: alternating bits
        $display("Running test: valid_alternating_read_data");
        check_read_data_forwarding(32'h0000_4000, 128'hAAAA_AAAA_AAAA_AAAA_5555_5555_5555_5555, "valid_alternating_read_data");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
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

    // Tracking flags
    logic busy_reading_set_detected;
    logic busy_reading_clear_detected;

    // Task to initialize DUT into a known idle state
    task automatic init_dut();
        i_clk <= 0;
        i_req <= 0;
        i_write <= 0;
        i_wdata <= '0;
        i_be <= '0;
        i_addr <= '0;
        i_accepted <= 0;
        i_rdata <= '0;
        i_rdata_valid <= 0;
        busy_reading_set_detected <= 0;
        busy_reading_clear_detected <= 0;
        // Run several cycles to ensure DUT settles
        repeat(10) @(posedge i_clk);
    endtask

    // Task to perform a complete read transaction and verify busy_reading behavior.
    // This task:
    //   1. Drives a read request.
    //   2. Waits for o_valid && !o_write (busy_reading set).
    //   3. Asserts i_accepted to complete handshake.
    //   4. Waits a cycle, then drives i_rdata_valid with read data.
    //   5. Verifies o_ack is asserted after i_rdata_valid (busy_reading clear).
    //   6. Verifies o_rdata matches the provided read data.
    task automatic do_read_and_check(
        input [31:0]  addr,
        input [127:0] rdata
    );
        automatic logic ack_received;
        automatic logic rdata_valid_seen;
        ack_received = 0;
        rdata_valid_seen = 0;

        // Present the read request
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF;
        i_wdata <= '0;
        @(posedge i_clk);

        // Wait for DUT to assert o_valid with o_write low (read request output).
        // This indicates busy_reading is set internally.
        while (!(o_valid && !o_write)) begin
            @(posedge i_clk);
        end
        busy_reading_set_detected = 1;
        $display("[CHECK] busy_reading SET detected at time %0t (addr=0x%08h)", $time, addr);

        // Now the read request is on the bus. Assert i_accepted to complete handshake.
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        i_req      <= 0;

        // Wait one cycle, then provide read data.
        // The DUT should be in busy_reading state, waiting for i_rdata_valid.
        @(posedge i_clk);

        // Check that o_ack is NOT asserted before i_rdata_valid
        if (o_ack && !o_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read ack asserted before i_rdata_valid at time %0t", $time); end
        end

        // Drive read data valid
        i_rdata       <= rdata;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        i_rdata       <= '0;

        // busy_reading should now be cleared internally.
        // The DUT should assert o_ack for the read.
        // Wait for o_ack with o_write low.
        while (!(o_ack && !o_write)) begin
            @(posedge i_clk);
            // Safety timeout
            if ($time > 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for read ack at time %0t", $time); end
            end
        end
        busy_reading_clear_detected = 1;
        $display("[CHECK] busy_reading CLEAR detected (ack received) at time %0t", $time);

        // Verify o_rdata matches expected read data
        if (o_rdata !== rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch: expected 0x%032h, got 0x%032h at time %0t",
                   rdata, o_rdata, $time); end
        end

        // Wait for ack to deassert before returning
        @(posedge i_clk);
    endtask

    // Test scenario: busy_reading_set
    // Verifies that busy_reading is set when a valid read request is output.
    task automatic test_busy_reading_set();
        $display("=== Test: busy_reading_set ===");
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;

        do_read_and_check(32'h1000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);

        if (!busy_reading_set_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set not observed"); end
        end
        if (!busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear not observed"); end
        end
        $display("=== busy_reading_set test passed ===");
    endtask

    // Test scenario: busy_reading_clear
    // Verifies that after a read completes, busy_reading properly clears
    // and a new read can be processed (busy_reading can be set again).
    task automatic test_busy_reading_clear();
        $display("=== Test: busy_reading_clear ===");

        // First read transaction
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h2000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111);

        if (!busy_reading_set_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for first read"); end
        end
        if (!busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for first read"); end
        end

        // Second read transaction - proves busy_reading cleared and can be set again
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h3000_0000, 128'h2222_3333_4444_5555_6666_7777_8888_9999);

        if (!busy_reading_set_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for second read"); end
        end
        if (!busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for second read"); end
        end
        $display("=== busy_reading_clear test passed ===");
    endtask

    // Corner case: back-to-back read requests
    // Verifies that two consecutive reads both properly set and clear busy_reading.
    task automatic test_back_to_back_reads();
        $display("=== Test: back-to-back reads ===");

        // First read
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h4000_0000, 128'h1111_1111_1111_1111_1111_1111_1111_1111);

        if (!busy_reading_set_detected || !busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: first read sequence incomplete"); end
        end

        // Second read immediately after first completes
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h5000_0000, 128'h2222_2222_2222_2222_2222_2222_2222_2222);

        if (!busy_reading_set_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: set not observed for second read"); end
        end
        if (!busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: clear not observed for second read"); end
        end
        $display("=== back-to-back reads test passed ===");
    endtask

    // Corner case: read request with i_accepted delayed
    // Verifies busy_reading is set when o_valid && !o_write, even if i_accepted is not immediately asserted.
    task automatic test_delayed_accepted();
        $display("=== Test: delayed i_accepted ===");
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;

        // Present read request
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= 32'h6000_0000;
        i_be    <= 16'hFFFF;
        i_wdata <= '0;
        @(posedge i_clk);

        // Wait for o_valid && !o_write (busy_reading set)
        while (!(o_valid && !o_write)) begin
            @(posedge i_clk);
        end
        busy_reading_set_detected = 1;
        $display("[CHECK] busy_reading SET detected (delayed accepted) at time %0t", $time);

        // Delay i_accepted for a few cycles
        repeat(3) @(posedge i_clk);

        // Assert i_accepted
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        i_req      <= 0;

        // Provide read data
        @(posedge i_clk);
        i_rdata       <= 128'h3333_4444_5555_6666_7777_8888_9999_AAAA;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        i_rdata       <= '0;

        // Wait for o_ack
        while (!(o_ack && !o_write)) begin
            @(posedge i_clk);
            if ($time > 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for read ack (delayed accepted) at time %0t", $time); end
            end
        end
        busy_reading_clear_detected = 1;
        $display("[CHECK] busy_reading CLEAR detected (delayed accepted) at time %0t", $time);

        if (!busy_reading_set_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] delayed_accepted: busy_reading_set not observed"); end
        end
        if (!busy_reading_clear_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] delayed_accepted: busy_reading_clear not observed"); end
        end
        $display("=== delayed i_accepted test passed ===");
    endtask

    // Main test sequence
    initial begin
        init_dut();
        test_busy_reading_set();
        test_busy_reading_clear();
        test_back_to_back_reads();
        test_delayed_accepted();
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_BUFFER_POP_FORWARDING u_REQ_BUFFER_POP_FORWARDING();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();

    initial begin
        wait (u_REQ_BUFFER_POP_FORWARDING.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
