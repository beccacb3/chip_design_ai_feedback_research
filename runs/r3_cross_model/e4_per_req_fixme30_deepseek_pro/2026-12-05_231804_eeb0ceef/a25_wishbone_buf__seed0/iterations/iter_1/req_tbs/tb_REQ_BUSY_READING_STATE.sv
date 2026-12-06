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

    // Tracking flags for busy_reading behavior
    logic observed_busy_reading_set;
    logic observed_busy_reading_clear;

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
        observed_busy_reading_set <= 0;
        observed_busy_reading_clear <= 0;
        // Run several cycles to ensure DUT settles
        repeat(10) @(posedge i_clk);
    endtask

    // Task to drive a read request and wait for it to be output on the bus.
    // The DUT outputs the request when o_valid is high and o_write is low.
    // We must assert i_accepted to allow the handshake to complete.
    task automatic drive_read_request(input [31:0] addr);
        // Present the read request
        i_req <= 1;
        i_write <= 0;
        i_addr <= addr;
        i_be <= 16'hFFFF;
        i_wdata <= '0;
        @(posedge i_clk);

        // Wait for DUT to assert o_valid with o_write low (read request output)
        while (!(o_valid && !o_write)) begin
            @(posedge i_clk);
        end

        // Now the read request is on the bus. Assert i_accepted to complete handshake.
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        i_req <= 0;
    endtask

    // Task to provide read data back to the DUT
    task automatic provide_read_data(input [127:0] data);
        i_rdata <= data;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        i_rdata <= '0;
    endtask

    // Task to verify busy_reading set and clear behavior for a single read transaction.
    // It monitors the sequence: read request output -> busy_reading set,
    // then i_rdata_valid -> busy_reading clear -> read ack.
    task automatic check_busy_reading_sequence();
        // Wait for o_valid high and o_write low (read request output)
        // This indicates busy_reading should be set internally.
        while (!(o_valid && !o_write)) begin
            @(posedge i_clk);
        end
        observed_busy_reading_set = 1;
        $display("[CHECK] busy_reading set observed at time %0t", $time);

        // Now busy_reading is set. The DUT should not assert o_ack for read
        // until i_rdata_valid is received.
        // Wait for i_rdata_valid to clear busy_reading.
        while (!i_rdata_valid) begin
            @(posedge i_clk);
            // Check that read ack is not asserted prematurely
            if (o_ack && !o_write) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read ack asserted before i_rdata_valid at time %0t", $time);
            end
        end

        // i_rdata_valid is now high. busy_reading should clear.
        observed_busy_reading_clear = 1;
        $display("[CHECK] busy_reading clear observed at time %0t", $time);

        // After data valid, the DUT should assert o_ack for the read.
        // Wait for o_ack with o_write low.
        while (!(o_ack && !o_write)) begin
            @(posedge i_clk);
        end
        $display("[CHECK] Read ack received after data valid at time %0t", $time);
    endtask

    // Test scenario: busy_reading_set
    task automatic test_busy_reading_set();
        $display("=== Test: busy_reading_set ===");
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // Initiate a read request and drive acceptance
        drive_read_request(32'h1000_0000);
        // Check busy_reading set/clear sequence
        check_busy_reading_sequence();
        // Provide read data to complete the transaction
        provide_read_data(128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0);
        // Wait for ack to be processed
        @(posedge i_clk);

        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_set not observed");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear not observed");
        end
        $display("=== busy_reading_set test passed ===");
    endtask

    // Test scenario: busy_reading_clear
    // Verifies that after a read completes, a new read can be processed
    // (busy_reading properly clears and can be set again).
    task automatic test_busy_reading_clear();
        $display("=== Test: busy_reading_clear ===");
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // First read transaction
        drive_read_request(32'h2000_0000);
        check_busy_reading_sequence();
        provide_read_data(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111);
        @(posedge i_clk);

        // Verify first transaction completed
        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: set not observed for first read");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] busy_reading_clear: clear not observed for first read");
        end

        // Reset tracking for second read
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // Second read transaction - proves busy_reading cleared and can be set again
        drive_read_request(32'h3000_0000);
        check_busy_reading_sequence();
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

    // Corner case: back-to-back read requests
    task automatic test_back_to_back_reads();
        $display("=== Test: back-to-back reads ===");
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // First read
        drive_read_request(32'h4000_0000);
        check_busy_reading_sequence();
        provide_read_data(128'h1111_1111_1111_1111_1111_1111_1111_1111);
        @(posedge i_clk);

        if (!observed_busy_reading_set || !observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: first read sequence incomplete");
        end

        // Reset tracking
        observed_busy_reading_set = 0;
        observed_busy_reading_clear = 0;

        // Second read immediately after first completes
        drive_read_request(32'h5000_0000);
        check_busy_reading_sequence();
        provide_read_data(128'h2222_2222_2222_2222_2222_2222_2222_2222);
        @(posedge i_clk);

        if (!observed_busy_reading_set) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: set not observed for second read");
        end
        if (!observed_busy_reading_clear) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] back-to-back: clear not observed for second read");
        end
        $display("=== back-to-back reads test passed ===");
    endtask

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
