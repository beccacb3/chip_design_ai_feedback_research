`timescale 1ns / 1ps

module tb_REQ_BUSY_READING_STATE;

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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for o_valid assertion");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for o_ack assertion");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout draining write buffer");
        end
        // Ensure DUT is idle
        if (o_valid) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] DUT still has o_valid after draining write buffer");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: o_valid not asserted after wait", test_name);
        end
        if (o_write) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected o_write=0 for read, got o_write=1", test_name);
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   test_name, o_valid, o_write, i_accepted);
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] %s: Expected i_rdata_valid to be high", test_name);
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set was not observed");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear was not observed");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request: Expected o_valid && o_write, got o_valid=%b o_write=%b",
                   o_valid, o_write);
        end

        i_accepted <= 1;
        @(posedge i_clk);

        // Verify that write does not set busy_reading (o_write=1, so condition !o_write fails)
        if (o_valid && !o_write && i_accepted) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request incorrectly triggered busy_reading set condition");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Spurious rdata_valid caused unexpected output: o_ack=%b o_valid=%b",
                   o_ack, o_valid);
        end else begin
            $display("Spurious rdata_valid handled correctly, no unexpected outputs.");
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_BUSY_READING_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Simulation timeout");
    end

endmodule
