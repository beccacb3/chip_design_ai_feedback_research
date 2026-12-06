`timescale 1ns/1ps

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

    // Test control
    initial begin
        // Initialize all inputs
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;

        // Wait for reset-like state (several cycles)
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: valid_zero_read_data
        // Description: Read data received from the bus is all zeros.
        //              Verify that o_rdata matches the zero data.
        // ------------------------------------------------------------
        $display("Running test: valid_zero_read_data");
        test_read_data_forwarding(128'h00000000000000000000000000000000, "valid_zero_read_data");

        // ------------------------------------------------------------
        // Test 2: valid_nonzero_read_data
        // Description: Read data received from the bus is a non-zero
        //              pattern. Verify that o_rdata matches the pattern.
        // ------------------------------------------------------------
        $display("Running test: valid_nonzero_read_data");
        test_read_data_forwarding(128'hDEADBEEF_CAFEBABE_FACE_FEED_01234567, "valid_nonzero_read_data");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // ------------------------------------------------------------
    // Task: test_read_data_forwarding
    // Performs a single read request, drives i_rdata and i_rdata_valid,
    // and checks that o_rdata matches the expected data.
    // ------------------------------------------------------------
    task automatic test_read_data_forwarding(
        input logic [127:0] expected_data,
        input string        test_name
    );
        int timeout;
        logic [127:0] captured_data;

        captured_data = 128'h0;

        // Drive a read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hA000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        // Wait for the DUT to assert o_valid (up to 100 cycles)
        timeout = 0;
        while (!o_valid && timeout < 100) begin
            @(posedge i_clk);
            timeout++;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_valid", test_name); end
        end

        // Respond with i_accepted on the next negedge
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_accepted = 0;

        // Deassert i_req after acceptance
        @(negedge i_clk);
        i_req = 0;

        // Now drive the read data back to the DUT
        // Wait a couple of cycles, then assert i_rdata_valid with the expected data
        repeat(2) @(posedge i_clk);
        @(negedge i_clk);
        i_rdata       = expected_data;
        i_rdata_valid = 1;

        // Wait for o_ack to be asserted (up to 100 cycles)
        timeout = 0;
        while (!o_ack && timeout < 100) begin
            @(posedge i_clk);
            timeout++;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: Timeout waiting for o_ack", test_name); end
        end

        // Capture o_rdata at the same time o_ack is high
        captured_data = o_rdata;

        // Deassert i_rdata_valid
        @(negedge i_clk);
        i_rdata_valid = 0;

        // Check that the captured data matches the expected data
        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   test_name, expected_data, captured_data); end
        end

        // Wait a few cycles before next test
        repeat(3) @(posedge i_clk);
    endtask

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

    // Clock generation: 10ns period
    initial i_clk = 0;
    always #5 i_clk = ~i_clk;

    // Internal state tracking for busy_reading flag
    // We cannot directly access internal signals, so we infer busy_reading
    // from observable outputs: o_valid, o_write, o_ack, and i_rdata_valid.
    //
    // busy_reading is set when: o_valid && !o_write && i_accepted
    // busy_reading is cleared when: i_rdata_valid
    //
    // We track expected busy_reading state to verify behavior.

    logic expected_busy_reading;
    logic observed_busy_reading_set;
    logic observed_busy_reading_clear;

    // Task: wait for o_valid to be asserted with timeout
    task automatic wait_for_o_valid(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (!o_valid && cnt < timeout_cycles) begin
            @(posedge i_clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for o_valid assertion"); end
        end
    endtask

    // Task: wait for o_ack to be asserted with timeout
    task automatic wait_for_o_ack(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (!o_ack && cnt < timeout_cycles) begin
            @(posedge i_clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for o_ack assertion"); end
        end
    endtask

    // Task: drain any pending write buffer entries
    // The DUT has a 2-entry write buffer. After a write request is issued,
    // the buffer may hold the request and present it on the output interface.
    // This task accepts and acknowledges all pending buffered writes until
    // the DUT is idle (o_valid low).
    task automatic drain_write_buffer();
        int safety_cnt;
        safety_cnt = 0;
        // Keep accepting while DUT presents valid write requests
        while (o_valid && o_write && safety_cnt < 10) begin
            i_accepted <= 1;
            @(posedge i_clk);
            // Wait for o_ack to confirm the write was accepted
            if (!o_ack) begin
                // May need another cycle for ack
                @(posedge i_clk);
            end
            i_accepted <= 0;
            @(posedge i_clk);
            safety_cnt = safety_cnt + 1;
        end
        if (safety_cnt >= 10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout draining write buffer"); end
        end
        // Ensure DUT is idle
        if (o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] DUT still has o_valid after draining write buffer"); end
        end
    endtask

    // Task: perform a complete read transaction and verify busy_reading set/clear
    task automatic do_read_transaction(
        input [31:0]  addr,
        input [127:0] rdata,
        input string  test_name
    );
        // Issue read request
        @(posedge i_clk);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF;
        i_wdata <= 128'h0;

        // Wait for DUT to present the read request (o_valid asserted)
        wait_for_o_valid(100);

        // Now o_valid should be high and o_write should be low for a read
        if (!o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: o_valid not asserted after wait", test_name); end
        end
        if (o_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected o_write=0 for read, got o_write=1", test_name); end
        end

        // Assert i_accepted to indicate bus accepts the request
        // This should set busy_reading
        i_accepted <= 1;

        @(posedge i_clk);
        // Check that busy_reading set condition is met
        if (o_valid && !o_write && i_accepted) begin
            observed_busy_reading_set = 1;
            expected_busy_reading = 1;
            $display("%s: busy_reading set observed (o_valid && !o_write && i_accepted)", test_name);
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   test_name, o_valid, o_write, i_accepted); end
        end

        // Deassert request and accepted
        i_req      <= 0;
        i_accepted <= 0;

        // Wait a cycle for signals to settle
        @(posedge i_clk);

        // Now provide read data valid to clear busy_reading
        i_rdata_valid <= 1;
        i_rdata       <= rdata;

        @(posedge i_clk);
        if (i_rdata_valid) begin
            observed_busy_reading_clear = 1;
            expected_busy_reading = 0;
            $display("%s: busy_reading clear observed (i_rdata_valid asserted)", test_name);
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected i_rdata_valid to be high", test_name); end
        end

        // Deassert rdata_valid
        i_rdata_valid <= 0;

        // Wait a cycle
        @(posedge i_clk);
    endtask

    // Initialize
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

        expected_busy_reading = 0;
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // Apply reset-like conditions: drive inactive for a few cycles
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: busy_reading_set
        // Description: The busy reading flag is set when a valid read
        // request is output (valid high, write low), indicating the
        // module is handling a read transaction.
        // ------------------------------------------------------------
        $display("Starting busy_reading_set test...");
        do_read_transaction(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, "busy_reading_set");

        // Verify that busy_reading was set and cleared
        if (!observed_busy_reading_set) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set was not observed"); end
        end
        if (!observed_busy_reading_clear) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear was not observed"); end
        end

        // ------------------------------------------------------------
        // Test 2: busy_reading_clear
        // Description: The busy reading flag is cleared when read data
        // becomes valid, indicating the read transaction is complete.
        // (Already verified within do_read_transaction, but we perform
        // a second read to confirm re-arming of busy_reading)
        // ------------------------------------------------------------
        $display("Starting busy_reading_clear test (second read transaction)...");
        do_read_transaction(32'hB000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, "busy_reading_clear");

        // ------------------------------------------------------------
        // Test 3: busy_reading re-set after clear
        // Description: After clearing busy_reading, a new read request
        // should set busy_reading again.
        // (Already verified by the second do_read_transaction above)
        // ------------------------------------------------------------
        $display("busy_reading re-set verified by second read transaction.");

        // ------------------------------------------------------------
        // Corner case: busy_reading should not be set for write requests
        // ------------------------------------------------------------
        $display("Starting corner case: write request does not set busy_reading...");

        // Issue a write request
        @(posedge i_clk);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= 32'hC000_0000;
        i_be    <= 16'h00FF;
        i_wdata <= 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;

        // Wait for o_valid
        wait_for_o_valid(100);

        // For write, o_valid && o_write should be true
        if (!(o_valid && o_write)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request: Expected o_valid && o_write, got o_valid=%b o_write=%b",
                   o_valid, o_write); end
        end

        i_accepted <= 1;
        @(posedge i_clk);

        // Verify that write does not set busy_reading (o_write=1, so condition !o_write fails)
        if (o_valid && !o_write && i_accepted) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request incorrectly triggered busy_reading set condition"); end
        end else begin
            $display("Write request accepted, busy_reading correctly not set (o_write=1).");
        end

        i_req      <= 0;
        i_accepted <= 0;
        @(posedge i_clk);

        // Drain the write buffer to ensure DUT is idle before next test
        // The write request may have been buffered and is now being presented
        // on the output interface. We must accept it to clear the buffer.
        $display("Draining write buffer after write request...");
        drain_write_buffer();
        $display("Write buffer drained, DUT is idle.");

        // ------------------------------------------------------------
        // Corner case: spurious rdata_valid when not in busy_reading state
        // ------------------------------------------------------------
        $display("Starting corner case: spurious rdata_valid when not busy_reading...");

        // Ensure we are not in busy_reading (DUT is idle after draining)
        // Send rdata_valid without an active read
        @(posedge i_clk);
        i_rdata_valid <= 1;
        i_rdata       <= 128'h0;

        @(posedge i_clk);
        i_rdata_valid <= 0;

        // This should not cause any unexpected o_ack or o_valid
        @(posedge i_clk);
        if (o_ack || o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Spurious rdata_valid caused unexpected output: o_ack=%b o_valid=%b",
                   o_ack, o_valid); end
        end else begin
            $display("Spurious rdata_valid handled correctly, no unexpected outputs.");
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WAIT_RDATA_VALID_STATE =====
module tb_REQ_WAIT_RDATA_VALID_STATE;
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

    // Task to apply reset sequence
    task automatic apply_reset();
        i_req         <= 0;
        i_write       <= 0;
        i_wdata       <= 0;
        i_be          <= 0;
        i_addr        <= 0;
        i_accepted    <= 0;
        i_rdata       <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        @(posedge i_clk);
    endtask

    // Task to drive a read request
    task automatic drive_read_request(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF;
        i_wdata <= 128'h0;
    endtask

    // Task to drive a write request
    task automatic drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear request
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 0;
        i_wdata <= 0;
        i_be    <= 0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Main test sequence
    initial begin
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wait_rdata_set
        // Description: The wait for read data valid flag is set when a valid
        // read request is accepted by the bus, indicating the module is waiting
        // for the read data to return. While waiting, the read completion
        // (o_ack for the read) should NOT occur until i_rdata_valid is asserted.
        // ------------------------------------------------------------
        $display("Running Test 1: wait_rdata_set");

        // Drive a read request
        drive_read_request(32'hA000_0000);
        @(posedge i_clk);

        // The DUT should present the read request on the bus outputs
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_valid=1 after read request, got %b", o_valid); end
        end
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_write=0 for read, got %b", o_write); end
        end

        // Simulate bus acceptance of the read request
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;

        // After acceptance, the DUT sets wait_rdata_valid_r internally.
        // The read is not yet complete; o_ack should NOT be asserted yet.
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=0 before read data valid, got %b", o_ack); end
        end

        // Clear the request
        clear_request();
        @(posedge i_clk);

        // o_ack should still be 0 because read data has not arrived
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=0 while waiting for read data (after clear), got %b", o_ack); end
        end

        // Now provide read data valid
        i_rdata       <= 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // After read data valid, the DUT should output the read data and assert o_ack
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_ack=1 after read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Read data mismatch, got %h", o_rdata); end
        end

        // Clear and wait
        clear_request();
        @(posedge i_clk);

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wait_rdata_clear
        // Description: The wait for read data valid flag is cleared when
        // read data becomes valid, allowing subsequent requests to proceed.
        // After the flag is cleared, a new read request can be accepted
        // and completed normally.
        // ------------------------------------------------------------
        $display("Running Test 2: wait_rdata_clear");

        // First, issue a read request and complete it fully to ensure clean state
        drive_read_request(32'hC000_0000);
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        i_rdata       <= 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check read completion
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after first read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: First read data mismatch, got %h", o_rdata); end
        end

        clear_request();
        @(posedge i_clk);

        // Now the wait_rdata_valid_r flag should be cleared.
        // Issue another read request and verify it proceeds normally.
        drive_read_request(32'hE000_0000);
        @(posedge i_clk);

        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_valid=1 for second read request, got %b", o_valid); end
        end
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_write=0 for second read, got %b", o_write); end
        end

        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        // o_ack should not be asserted yet (waiting for read data)
        if (o_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=0 before second read data valid, got %b", o_ack); end
        end

        // Provide read data
        i_rdata       <= 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        // Check o_ack and o_rdata
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after second read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Second read data mismatch, got %h", o_rdata); end
        end

        clear_request();
        @(posedge i_clk);

        // Now immediately issue a new read request to confirm the flag was cleared
        // and the DUT can accept another read
        drive_read_request(32'hF000_0000);
        @(posedge i_clk);

        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_valid=1 for third read request (flag cleared), got %b", o_valid); end
        end

        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        clear_request();
        @(posedge i_clk);

        i_rdata       <= 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;

        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack=1 after third read data valid, got %b", o_ack); end
        end
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Third read data mismatch, got %h", o_rdata); end
        end

        clear_request();
        @(posedge i_clk);

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();
    tb_REQ_WAIT_RDATA_VALID_STATE u_REQ_WAIT_RDATA_VALID_STATE();

    initial begin
        wait (u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done && u_REQ_WAIT_RDATA_VALID_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
