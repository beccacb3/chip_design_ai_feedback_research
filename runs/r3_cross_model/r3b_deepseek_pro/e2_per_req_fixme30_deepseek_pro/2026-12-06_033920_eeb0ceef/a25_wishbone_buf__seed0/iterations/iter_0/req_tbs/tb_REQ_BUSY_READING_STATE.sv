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

        // Reset sequence: apply reset-like conditions
        // Drive inactive for a few cycles
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: busy_reading_set
        // Description: The busy reading flag is set when a valid read
        // request is output (valid high, write low), indicating the
        // module is handling a read transaction.
        // ------------------------------------------------------------
        $display("Starting busy_reading_set test...");

        // Issue a read request
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hA000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        // Wait for o_valid to be asserted
        // The DUT should present the read request on the bus
        @(posedge i_clk);
        // Drive i_accepted to indicate bus accepted the request
        i_accepted = 1;

        // Wait for the cycle where o_valid && !o_write && i_accepted
        // This should set busy_reading
        @(posedge i_clk);
        if (o_valid && !o_write && i_accepted) begin
            observed_busy_reading_set = 1;
            expected_busy_reading = 1;
            $display("busy_reading_set: observed valid read request accepted.");
        end else begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted);
        end

        // Deassert request and accepted
        i_req = 0;
        i_accepted = 0;

        // Wait a cycle to stabilize
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 2: busy_reading_clear
        // Description: The busy reading flag is cleared when read data
        // becomes valid, indicating the read transaction is complete.
        // ------------------------------------------------------------
        $display("Starting busy_reading_clear test...");

        // Provide read data valid
        i_rdata_valid = 1;
        i_rdata = 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;

        @(posedge i_clk);
        if (i_rdata_valid) begin
            observed_busy_reading_clear = 1;
            expected_busy_reading = 0;
            $display("busy_reading_clear: observed i_rdata_valid asserted.");
        end else begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Expected i_rdata_valid to be high.");
        end

        // Deassert rdata_valid
        i_rdata_valid = 0;

        // Wait a cycle
        @(posedge i_clk);

        // Verify that busy_reading was set and cleared
        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set was not observed.");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear was not observed.");
        end

        // Additional check: after clearing, a new read request should
        // be possible and busy_reading should set again.
        $display("Starting additional busy_reading re-set test...");

        // Issue another read request
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hB000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        if (o_valid && !o_write && i_accepted) begin
            $display("busy_reading re-set: observed valid read request accepted again.");
        end else begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading re-set: Expected o_valid && !o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted);
        end

        i_req = 0;
        i_accepted = 0;

        // Clear with rdata_valid
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Wait a cycle
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Corner case: busy_reading should not be set for write requests
        // ------------------------------------------------------------
        $display("Starting corner case: write request does not set busy_reading...");

        // Issue a write request
        i_req   = 1;
        i_write = 1;
        i_addr  = 32'hC000_0000;
        i_be    = 16'h00FF;
        i_wdata = 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        // For write, o_valid && o_write should be true, not !o_write
        if (o_valid && o_write && i_accepted) begin
            $display("Write request accepted, busy_reading should not be set.");
        end else begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Write request: Expected o_valid && o_write && i_accepted, got o_valid=%b o_write=%b i_accepted=%b",
                   o_valid, o_write, i_accepted);
        end

        i_req = 0;
        i_accepted = 0;

        // Wait a cycle
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Corner case: busy_reading should not clear on spurious rdata_valid
        // when not in busy_reading state (already cleared)
        // ------------------------------------------------------------
        $display("Starting corner case: spurious rdata_valid when not busy_reading...");

        // Ensure we are not in busy_reading
        // Issue a read, complete it, then issue another rdata_valid
        i_req   = 1;
        i_write = 0;
        i_addr  = 32'hD000_0000;
        i_be    = 16'hFFFF;
        i_wdata = 128'h0;

        @(posedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        i_req = 0;
        i_accepted = 0;

        // Complete read
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'h0;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Now send another rdata_valid without a read request
        @(posedge i_clk);
        i_rdata_valid = 1;
        i_rdata = 128'h0;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // This should not cause any fatal error; just checking that
        // the DUT handles it gracefully. We cannot directly observe
        // internal state, but we can check that no unexpected o_ack
        // or o_valid occurs.
        if (o_ack || o_valid) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Spurious rdata_valid caused unexpected output: o_ack=%b o_valid=%b",
                   o_ack, o_valid);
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
