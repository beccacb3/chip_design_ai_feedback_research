`timescale 1ns/1ps

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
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
    always #5 i_clk = ~i_clk;

    // Task to reset the DUT (apply initial conditions and wait)
    task automatic reset_dut();
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
        // Apply reset-like state: drive inputs low for a few cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request on the input interface
    task automatic drive_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear input request signals
    task automatic clear_input_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to wait for o_ack with timeout
    task automatic wait_for_ack(input int max_cycles);
        int cycle_count;
        cycle_count = 0;
        while (o_ack !== 1'b1 && cycle_count < max_cycles) begin
            @(posedge i_clk);
            cycle_count = cycle_count + 1;
        end
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_ack not asserted within %0d cycles.", max_cycles); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();

        // ------------------------------------------------------------
        // Test: Simultaneous Push and Pop
        // Description: When a push and pop occur simultaneously (a new
        // request is buffered while an existing buffered request is
        // forwarded and accepted), the buffer used count remains
        // unchanged since one entry is added and one is removed.
        // ------------------------------------------------------------

        $display("Starting REQ_SIMULTANEOUS_PUSH_POP test...");

        // Step 1: Push a first write request into the buffer.
        // Drive a write request. The DUT should accept it (o_ack) and
        // buffer it because i_accepted is low initially.
        @(posedge i_clk);
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001, 16'hFFFF);
        @(posedge i_clk);
        // Wait for o_ack to indicate the request was accepted (buffered)
        wait_for_ack(5);
        // Clear input request after it's been accepted
        clear_input_request();
        @(posedge i_clk);

        // Now the buffer should have 1 entry (used count = 1).
        // The DUT should present this buffered request on the output
        // (o_valid should be high, o_write=1, o_addr, o_wdata, o_be
        // matching the first request).
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not asserted after buffering first write."); end
        end
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for buffered write."); end
        end
        if (o_addr !== 32'hA000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for first buffered write."); end
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for first buffered write."); end
        end
        if (o_be !== 16'hFFFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for first buffered write."); end
        end

        // Step 2: Prepare for simultaneous push and pop.
        // We will drive a second write request (to be pushed) while
        // simultaneously asserting i_accepted to pop the first request.
        // The buffer used count should remain 1 after this cycle.

        // Drive the second write request on the input
        @(posedge i_clk);
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        // Assert i_accepted to accept the currently presented (first) request
        i_accepted <= 1;

        // Wait for the DUT to process the simultaneous push/pop.
        // The DUT should acknowledge the new write request (push) and
        // pop the first request because i_accepted was high.
        // We wait for o_ack to be asserted for the second request.
        wait_for_ack(5);

        // After this cycle, the first request is popped, second is pushed.
        // The output should now reflect the second request (since buffer
        // is not empty, it presents the next entry).
        // Clear input request and i_accepted
        clear_input_request();
        i_accepted <= 0;
        @(posedge i_clk);

        // Check that o_valid is still high (buffer not empty)
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid deasserted after simultaneous push/pop; buffer should not be empty.");
        end
        // Check that the output now corresponds to the second write request
        if (o_write !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_write not high for second buffered write after simultaneous push/pop."); end
        end
        if (o_addr !== 32'hB000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_addr mismatch for second buffered write after simultaneous push/pop."); end
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch for second buffered write after simultaneous push/pop."); end
        end
        if (o_be !== 16'h00FF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_be mismatch for second buffered write after simultaneous push/pop."); end
        end

        // Step 3: Verify that the buffer used count is indeed 1 by
        // popping the remaining entry and checking that the buffer
        // becomes empty.
        // Assert i_accepted to pop the second request
        @(posedge i_clk);
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        // After popping, the buffer should be empty, o_valid should go low.
        // Wait a couple of cycles for the DUT to update o_valid.
        repeat(2) @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not deasserted after popping the last entry; buffer should be empty.");
        end

        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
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

    // Task to reset DUT to a known state
    task automatic reset_dut();
        i_clk         = 0;
        i_req         = 0;
        i_write       = 0;
        i_wdata       = 128'h0;
        i_be          = 16'h0;
        i_addr        = 32'h0;
        i_accepted    = 0;
        i_rdata       = 128'h0;
        i_rdata_valid = 0;
        repeat(4) @(posedge i_clk);
    endtask

    // Task to perform a read request and check data forwarding
    task automatic check_read_data_forwarding(
        input [31:0]  addr,
        input [127:0] expected_rdata,
        input string  scenario_name
    );
        // Drive read request
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = addr;
        i_be    = 16'hFFFF; // All bytes enabled (not critical for read)
        i_wdata = 128'h0;

        // Wait for o_valid to be asserted (request accepted by bus)
        @(posedge i_clk);
        i_req = 0;
        // Wait until DUT asserts o_valid (request forwarded to bus)
        while (!o_valid) @(posedge i_clk);

        // Bus accepts the request
        @(negedge i_clk);
        i_accepted = 1;

        @(posedge i_clk);
        i_accepted = 0;

        // Now DUT should be waiting for read data (busy_reading_r / wait_rdata_valid_r)
        // Provide read data after some cycles
        repeat(2) @(posedge i_clk);

        @(negedge i_clk);
        i_rdata       = expected_rdata;
        i_rdata_valid = 1;

        @(posedge i_clk);
        i_rdata_valid = 0;

        // Check that o_rdata matches expected data when o_ack is asserted
        // According to spec, o_ack indicates successful completion of read
        // and o_rdata should be valid at that time.
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_ack not asserted after read data valid", scenario_name); end
        end

        if (o_rdata !== expected_rdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_rdata mismatch. Expected 0x%h, got 0x%h",
                   scenario_name, expected_rdata, o_rdata); end
        end

        // Ensure o_valid is deasserted after completion (or at least not stuck)
        @(posedge i_clk);
        // After ack, DUT should return to idle (o_valid low, unless another request pending)
        // We don't strictly require o_valid low immediately, but for a single read it should go low.
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s: o_valid not deasserted after read completion", scenario_name); end
        end

        $display("PASS: [REQ_READ_DATA_FORWARDING] %s", scenario_name);
    endtask

    // Main test sequence
    initial begin
        reset_dut();

        // Scenario 1: valid_zero_read_data
        check_read_data_forwarding(32'hA000_0000, 128'h0, "valid_zero_read_data");

        // Scenario 2: valid_nonzero_read_data
        check_read_data_forwarding(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_1234, "valid_nonzero_read_data");

        // Additional corner: all ones
        check_read_data_forwarding(32'hC000_0000, {128{1'b1}}, "valid_all_ones_read_data");

        // Additional corner: alternating bits
        check_read_data_forwarding(32'hD000_0000, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, "valid_alternating_read_data");

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_FORWARDING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();

    initial begin
        wait (u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
