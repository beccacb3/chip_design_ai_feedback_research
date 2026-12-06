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

        // Wait for reset-like state (several cycles with no activity)
        repeat(5) @(posedge i_clk);

        // Run the tests
        test_busy_reading_set();
        test_busy_reading_clear();

        $display("PASS: [REQ_BUSY_READING_STATE]");
        $finish;
    end

    //----------------------------------------------------------------------
    // Helper: Wait for o_ack to assert with timeout
    //----------------------------------------------------------------------
    task automatic wait_for_o_ack(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (o_ack !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge i_clk);
            cnt = cnt + 1;
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] wait_for_o_ack: o_ack did not assert within %0d cycles", timeout_cycles);
        end
    endtask

    //----------------------------------------------------------------------
    // Task: test_busy_reading_set
    // Description: Verify that busy_reading_r is set when a valid read
    // request is output (o_valid high, o_write low). The internal signal
    // busy_reading_r is not directly observable, but we can infer its
    // behavior from the DUT outputs and subsequent state transitions.
    // When busy_reading_r is set, the DUT should be in a state where it
    // is waiting for read data (i_rdata_valid). We check that after a
    // read request is accepted, the DUT does not output another valid
    // until the read data arrives, and that o_write remains low during
    // the read transaction.
    //----------------------------------------------------------------------
    task automatic test_busy_reading_set();
        logic o_ack_seen;
        begin
            o_ack_seen = 0;

            // Drive a read request
            @(negedge i_clk);
            i_req   = 1;
            i_write = 0;
            i_addr  = 32'hA000_0000;
            i_be    = 16'hFFFF;
            i_wdata = 128'h0;

            // Wait for the DUT to output the request (o_valid high, o_write low)
            // and for the bus to accept it (i_accepted high)
            @(posedge i_clk);
            i_accepted = 1;

            // Wait one cycle for acceptance to be registered
            @(posedge i_clk);
            i_req      = 0;
            i_accepted = 0;

            // At this point, the DUT should have set busy_reading_r.
            // We verify that o_valid is low (no new request being output)
            // and o_write is low (still a read transaction).
            // Also, o_ack should be low because read data hasn't arrived yet.
            @(negedge i_clk);
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_valid=0 after read request accepted, got %b", o_valid);
            end
            if (o_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_write=0 during read transaction, got %b", o_write);
            end
            if (o_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_ack=0 before read data valid, got %b", o_ack);
            end

            // Now provide read data to complete the transaction and clear busy_reading_r.
            // Drive i_rdata_valid high at negedge so it is stable before posedge.
            @(negedge i_clk);
            i_rdata       = 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
            i_rdata_valid = 1;

            // At the posedge, the DUT samples i_rdata_valid high.
            // o_ack should be asserted during this cycle (combinationally or registered).
            // We check o_ack at the posedge while i_rdata_valid is still high.
            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_ack=1 at posedge with i_rdata_valid high, got %b", o_ack);
            end
            if (o_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Read data mismatch at o_ack, got %h", o_rdata);
            end
            o_ack_seen = 1;

            // Deassert i_rdata_valid after the posedge
            i_rdata_valid = 0;

            // After read data valid, busy_reading_r should be cleared.
            // o_ack may be deasserted now. Verify o_valid is low (not starting a new transaction).
            @(negedge i_clk);
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: Expected o_valid=0 after read completion, got %b", o_valid);
            end

            // Ensure o_ack was seen at least once
            if (!o_ack_seen) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set: o_ack was never asserted during read completion");
            end

            // Clear any remaining state
            @(posedge i_clk);
            i_req   = 0;
            i_write = 0;
        end
    endtask

    //----------------------------------------------------------------------
    // Task: test_busy_reading_clear
    // Description: Verify that busy_reading_r is cleared when read data
    // becomes valid (i_rdata_valid high). After clearing, the DUT should
    // be able to accept a new request. We perform a read, wait for data,
    // then immediately issue a write request to confirm the DUT is no
    // longer busy with the read.
    //----------------------------------------------------------------------
    task automatic test_busy_reading_clear();
        logic o_ack_seen;
        begin
            o_ack_seen = 0;

            // Issue a read request
            @(negedge i_clk);
            i_req   = 1;
            i_write = 0;
            i_addr  = 32'hB000_0000;
            i_be    = 16'h00FF;
            i_wdata = 128'h0;

            @(posedge i_clk);
            i_accepted = 1;

            @(posedge i_clk);
            i_req      = 0;
            i_accepted = 0;

            // Provide read data
            @(negedge i_clk);
            i_rdata       = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
            i_rdata_valid = 1;

            // Check o_ack and o_rdata at posedge while i_rdata_valid is high
            @(posedge i_clk);
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Expected o_ack=1 at posedge with i_rdata_valid high, got %b", o_ack);
            end
            if (o_rdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Read data mismatch, got %h", o_rdata);
            end
            o_ack_seen = 1;

            // Deassert i_rdata_valid
            i_rdata_valid = 0;

            // Ensure o_ack was seen
            if (!o_ack_seen) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: o_ack was never asserted during read completion");
            end

            // Now busy_reading_r should be cleared. Issue a write request
            // to verify the DUT can accept a new transaction.
            // Wait one cycle to ensure the DUT is idle.
            @(posedge i_clk);

            // Drive write request
            @(negedge i_clk);
            i_req   = 1;
            i_write = 1;
            i_addr  = 32'hC000_0000;
            i_be    = 16'hFFFF;
            i_wdata = 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321;

            // Wait for o_valid to assert, indicating the DUT is presenting the write
            // to the bus. Then assert i_accepted to complete the handshake.
            @(posedge i_clk);
            if (o_valid !== 1'b1) begin
                // If o_valid is not yet asserted, wait a few cycles for it
                repeat(3) @(posedge i_clk);
                if (o_valid !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Expected o_valid=1 for write request, got %b", o_valid);
                end
            end

            // Check that the write outputs are correct when o_valid is high
            if (o_write !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Expected o_write=1 for write, got %b", o_write);
            end
            if (o_wdata !== 128'h1234_5678_9ABC_DEF0_0FED_CBA9_8765_4321) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Write data mismatch, got %h", o_wdata);
            end
            if (o_addr !== 32'hC000_0000) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Write address mismatch, got %h", o_addr);
            end
            if (o_be !== 16'hFFFF) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: Write byte enable mismatch, got %h", o_be);
            end

            // Complete the handshake: assert i_accepted
            i_accepted = 1;
            @(posedge i_clk);
            i_req      = 0;
            i_accepted = 0;

            // Now wait for o_ack to assert. The write may be buffered or
            // acknowledged immediately. Use a timeout to avoid infinite wait.
            wait_for_o_ack(10);

            // Clear inputs
            @(posedge i_clk);
            i_req   = 0;
            i_write = 0;
        end
    endtask

endmodule
