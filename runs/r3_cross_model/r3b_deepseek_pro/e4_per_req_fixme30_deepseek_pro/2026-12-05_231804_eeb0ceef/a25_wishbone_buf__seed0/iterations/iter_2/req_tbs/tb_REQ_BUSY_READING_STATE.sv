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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read ack asserted before i_rdata_valid at time %0t", $time);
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
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for read ack at time %0t", $time);
            end
        end
        busy_reading_clear_detected = 1;
        $display("[CHECK] busy_reading CLEAR detected (ack received) at time %0t", $time);

        // Verify o_rdata matches expected read data
        if (o_rdata !== rdata) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch: expected 0x%032h, got 0x%032h at time %0t",
                   rdata, o_rdata, $time);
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set not observed");
        end
        if (!busy_reading_clear_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear not observed");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for first read");
        end
        if (!busy_reading_clear_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for first read");
        end

        // Second read transaction - proves busy_reading cleared and can be set again
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h3000_0000, 128'h2222_3333_4444_5555_6666_7777_8888_9999);

        if (!busy_reading_set_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for second read");
        end
        if (!busy_reading_clear_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for second read");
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
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: first read sequence incomplete");
        end

        // Second read immediately after first completes
        busy_reading_set_detected   = 0;
        busy_reading_clear_detected = 0;
        do_read_and_check(32'h5000_0000, 128'h2222_2222_2222_2222_2222_2222_2222_2222);

        if (!busy_reading_set_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: set not observed for second read");
        end
        if (!busy_reading_clear_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: clear not observed for second read");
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
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Timeout waiting for read ack (delayed accepted) at time %0t", $time);
            end
        end
        busy_reading_clear_detected = 1;
        $display("[CHECK] busy_reading CLEAR detected (delayed accepted) at time %0t", $time);

        if (!busy_reading_set_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] delayed_accepted: busy_reading_set not observed");
        end
        if (!busy_reading_clear_detected) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] delayed_accepted: busy_reading_clear not observed");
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
        $finish;
    end

endmodule
