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

    // Internal state tracking for busy_reading flag
    // We infer busy_reading from observable outputs and behavior:
    // busy_reading is set when a valid read request is output (o_valid high, o_write low)
    // and cleared when i_rdata_valid is high.
    // We track expected busy_reading state independently.
    logic expected_busy_reading;
    logic observed_busy_reading_set;
    logic observed_busy_reading_clear;

    // Task to apply reset-like initial conditions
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
        expected_busy_reading <= 0;
        observed_busy_reading_set <= 0;
        observed_busy_reading_clear <= 0;
        // Apply a few cycles of reset-like state (no explicit reset port, so drive inactive)
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a read request and wait for acceptance
    task automatic drive_read_request(input [31:0] addr);
        i_req <= 1;
        i_write <= 0;
        i_addr <= addr;
        i_be <= '1; // all bytes valid
        i_wdata <= '0;
        @(posedge i_clk);
        // Wait until accepted
        while (!i_accepted) begin
            @(posedge i_clk);
        end
        i_req <= 0;
    endtask

    // Task to provide read data back
    task automatic provide_read_data(input [127:0] data);
        i_rdata <= data;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        i_rdata <= '0;
    endtask

    // Check busy_reading set condition
    // According to spec: busy_reading flag is set when a valid read request is output
    // (o_valid high, o_write low). We detect this by monitoring o_valid and o_write.
    // We cannot directly observe internal busy_reading_r, but we can infer it from behavior:
    // After a read request is output, the module should not output another read request
    // until i_rdata_valid is received. Also, o_ack for read should come after data valid.
    // We'll check that after o_valid & ~o_write, the module waits for i_rdata_valid before
    // completing the read transaction (o_ack for read).
    task automatic check_busy_reading_set();
        // Wait for o_valid high and o_write low
        while (!(o_valid && !o_write)) begin
            @(posedge i_clk);
        end
        // Now busy_reading should be set internally.
        // We verify that no new read request is output until i_rdata_valid.
        // Also, o_ack for read should not occur before i_rdata_valid.
        // We'll set a flag that we observed the set condition.
        observed_busy_reading_set = 1;
        $display("[CHECK] busy_reading set observed at time %0t", $time);
        // Now wait for i_rdata_valid to clear it.
        // During this time, o_ack should not be asserted for read (o_write low).
        while (!i_rdata_valid) begin
            @(posedge i_clk);
            if (o_ack && !o_write) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read ack asserted before i_rdata_valid");
            end
            // Also check that no new read request is output (o_valid high, o_write low)
            // Actually, o_valid might stay high? The spec says busy_reading flag is set,
            // but o_valid behavior is not explicitly defined during busy_reading.
            // We'll just ensure that if o_valid is high and o_write low, it's the same request.
            // We'll not check o_valid here to avoid over-constraining.
        end
        // i_rdata_valid is high now, busy_reading should clear.
        observed_busy_reading_clear = 1;
        $display("[CHECK] busy_reading clear observed at time %0t", $time);
        // After this, read ack should come (o_ack high, o_write low)
        // Wait for o_ack
        while (!(o_ack && !o_write)) begin
            @(posedge i_clk);
        end
        $display("[CHECK] Read ack received after data valid at time %0t", $time);
    endtask

    // Test scenario: busy_reading_set
    task automatic test_busy_reading_set();
        $display("=== Test: busy_reading_set ===");
        // Drive a read request
        drive_read_request(32'h1000_0000);
        // Check that busy_reading is set when read request is output
        check_busy_reading_set();
        // Provide read data to complete transaction
        provide_read_data(128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);
        // Wait a cycle
        @(posedge i_clk);
        // Verify that busy_reading is cleared after data valid
        // We already checked clear in check_busy_reading_set.
        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set not observed");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear not observed");
        end
        $display("=== busy_reading_set test passed ===");
    endtask

    // Test scenario: busy_reading_clear
    task automatic test_busy_reading_clear();
        $display("=== Test: busy_reading_clear ===");
        // Reset tracking flags
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;
        // Drive a read request
        drive_read_request(32'h2000_0000);
        // Check busy_reading set
        check_busy_reading_set();
        // Provide read data
        provide_read_data(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111);
        @(posedge i_clk);
        // After data valid and ack, busy_reading should be cleared.
        // We can verify by issuing another read request immediately and checking
        // that it is accepted and processed without interference.
        // Drive another read request
        drive_read_request(32'h3000_0000);
        // Check busy_reading set again
        check_busy_reading_set();
        provide_read_data(128'h2222_3333_4444_5555_6666_7777_8888_9999);
        @(posedge i_clk);
        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for second read");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for second read");
        end
        $display("=== busy_reading_clear test passed ===");
    endtask

    // Additional corner case: back-to-back read requests
    task automatic test_back_to_back_reads();
        $display("=== Test: back-to-back reads ===");
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;
        // First read
        drive_read_request(32'h4000_0000);
        check_busy_reading_set();
        provide_read_data(128'h1111_1111_1111_1111_1111_1111_1111_1111);
        @(posedge i_clk);
        // Second read immediately
        drive_read_request(32'h5000_0000);
        check_busy_reading_set();
        provide_read_data(128'h2222_2222_2222_2222_2222_2222_2222_2222);
        @(posedge i_clk);
        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: set not observed");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: clear not observed");
        end
        $display("=== back-to-back reads test passed ===");
    endtask

    // Corner case: read request while buffer has pending writes?
    // Not required for this target group, but we can test that busy_reading
    // is independent of write buffer state. We'll skip to keep focus.

    // Main test sequence
    initial begin
        init_dut();
        test_busy_reading_set();
        test_busy_reading_clear();
        test_back_to_back_reads();
        $display("PASS: [REQ_BUSY_READING_STATE]");
        $finish;
    end

endmodule
