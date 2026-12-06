// Self-checking testbench for a25_wishbone_buf
// Covers all requirement groups from the specification.
// Fixed timing: drive inputs after posedge, wait full cycle, then check outputs.

`timescale 1ns / 1ps

module tb_a25_wishbone_buf;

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
        .i_clk        (i_clk),
        .i_req        (i_req),
        .i_write      (i_write),
        .i_wdata      (i_wdata),
        .i_be         (i_be),
        .i_addr       (i_addr),
        .o_rdata      (o_rdata),
        .o_ack        (o_ack),
        .o_valid      (o_valid),
        .i_accepted   (i_accepted),
        .o_write      (o_write),
        .o_wdata      (o_wdata),
        .o_be         (o_be),
        .o_addr       (o_addr),
        .i_rdata      (i_rdata),
        .i_rdata_valid(i_rdata_valid)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test control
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

        // Wait for reset-like state to settle
        repeat (4) @(posedge i_clk);

        // Run all tests
        test_output_direct_write();
        test_output_direct_read();
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();
        test_pop_buffered_request();
        test_pop_with_multiple_buffered();
        test_simultaneous_push_pop();
        test_ack_owed_set();
        test_ack_owed_clear();
        test_ack_direct_write();
        test_ack_read_data_valid();
        test_ack_owed_pop();
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();
        test_valid_zero_read_data();
        test_valid_nonzero_read_data();
        test_busy_reading_set();
        test_busy_reading_clear();
        test_wait_rdata_set();
        test_wait_rdata_clear();

        $display("ALL TESTS PASSED");
        $finish;
    end

    //----------------------------------------------------------------------
    // Helper: drive all DUT inputs after posedge, then wait one full cycle.
    // After this task returns, the DUT has sampled the inputs at the next
    // posedge and updated its registered outputs. The caller can then check
    // outputs which reflect the newly driven inputs.
    //----------------------------------------------------------------------
    task drive_and_wait(
        input logic req,
        input logic write,
        input logic [127:0] wdata,
        input logic [15:0] be,
        input logic [31:0] addr,
        input logic accepted,
        input logic [127:0] rdata,
        input logic rdata_valid
    );
        // Drive inputs shortly after posedge to avoid races
        @(posedge i_clk);
        #1;
        i_req        <= req;
        i_write      <= write;
        i_wdata      <= wdata;
        i_be         <= be;
        i_addr       <= addr;
        i_accepted   <= accepted;
        i_rdata      <= rdata;
        i_rdata_valid <= rdata_valid;
        // Wait for the next posedge where DUT samples these inputs
        @(posedge i_clk);
        #1; // small delay to allow output propagation
    endtask

    //----------------------------------------------------------------------
    // Helper: drive idle inputs and wait one cycle
    //----------------------------------------------------------------------
    task idle_cycle();
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
    endtask

    //----------------------------------------------------------------------
    // Helper: drain the buffer completely by popping all entries.
    // Asserts i_accepted=1 with no new request until buffer is empty.
    // Buffer depth is 2, so at most 2 pops are needed.
    // Only accepts when o_valid is high to properly pop.
    //----------------------------------------------------------------------
    task drain_buffer();
        integer i;
        for (i = 0; i < 4; i++) begin
            // Wait until we see what the DUT outputs
            @(posedge i_clk);
            #1;
            if (o_valid === 1'b1) begin
                // Drive accept to pop
                i_req        <= 0;
                i_write      <= 0;
                i_wdata      <= 128'h0;
                i_be         <= 16'h0;
                i_addr       <= 32'h0;
                i_accepted   <= 1;
                i_rdata      <= 128'h0;
                i_rdata_valid <= 0;
                @(posedge i_clk);
                #1;
            end else begin
                // Buffer empty, drive idle
                i_req        <= 0;
                i_write      <= 0;
                i_wdata      <= 128'h0;
                i_be         <= 16'h0;
                i_addr       <= 32'h0;
                i_accepted   <= 0;
                i_rdata      <= 128'h0;
                i_rdata_valid <= 0;
                @(posedge i_clk);
                #1;
                // If still no valid, we are done
                if (o_valid !== 1'b1) break;
            end
        end
    endtask

    //----------------------------------------------------------------------
    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
    //----------------------------------------------------------------------
    task test_output_direct_write();
        $display("[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write");
        drain_buffer();
        // Buffer empty, direct write request.
        drive_and_wait(1, 1, 128'hAABBCCDD, 16'h00FF, 32'hDEADBEEF, 0, 128'h0, 0);
        // Outputs now reflect the registered direct write
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_valid not high for direct write");
        if (o_write !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_write not high for direct write");
        if (o_wdata !== 128'hAABBCCDD) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_wdata mismatch");
        if (o_be !== 16'h00FF) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_be mismatch");
        if (o_addr !== 32'hDEADBEEF) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_addr mismatch");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
    //----------------------------------------------------------------------
    task test_output_direct_read();
        $display("[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read");
        drain_buffer();
        // Buffer empty, direct read request: o_be should be all ones
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'hCAFEBABE, 0, 128'h0, 0);
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_valid not high for direct read");
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_write not low for direct read");
        if (o_be !== 16'hFFFF) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_be not all ones for direct read");
        if (o_addr !== 32'hCAFEBABE) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] o_addr mismatch for direct read");
        // Accept the read and provide read data to complete the transaction
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
    //----------------------------------------------------------------------
    task test_write_request_with_buffer_space();
        $display("[REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space");
        drain_buffer();
        // Push a write request into empty buffer
        drive_and_wait(1, 1, 128'h1, 16'h1, 32'h100, 0, 128'h0, 0);
        // Now buffer should have 1 entry. Next cycle, no new request, check outputs from buffer.
        idle_cycle();
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not high after buffering write");
        if (o_write !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write not high from buffer");
        if (o_wdata !== 128'h1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch from buffer");
        if (o_be !== 16'h1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch from buffer");
        if (o_addr !== 32'h100) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch from buffer");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
    //----------------------------------------------------------------------
    task test_write_request_buffer_one_slot();
        $display("[REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot");
        drain_buffer();
        // Fill one slot, then push another to fill second slot
        drive_and_wait(1, 1, 128'hA, 16'hA, 32'hA0, 0, 128'h0, 0);
        idle_cycle();
        drive_and_wait(1, 1, 128'hB, 16'hB, 32'hB0, 0, 128'h0, 0);
        idle_cycle();
        // Buffer should have 2 entries. Check outputs from first entry.
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not high with 2 buffered");
        if (o_wdata !== 128'hA) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch for first buffered entry");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
    //----------------------------------------------------------------------
    task test_write_request_buffer_full();
        $display("[REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full");
        drain_buffer();
        // Fill buffer completely (2 entries)
        drive_and_wait(1, 1, 128'hC, 16'hC, 32'hC0, 0, 128'h0, 0);
        idle_cycle();
        drive_and_wait(1, 1, 128'hD, 16'hD, 32'hD0, 0, 128'h0, 0);
        idle_cycle();
        // Now buffer full. Next write request should not be accepted (no push)
        drive_and_wait(1, 1, 128'hE, 16'hE, 32'hE0, 0, 128'h0, 0);
        // Check that o_valid is still high (buffered data) but new request not buffered
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not high when buffer full");
        // Pop one to make space
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Now buffer has one slot free, push should succeed
        drive_and_wait(1, 1, 128'hF, 16'hF, 32'hF0, 0, 128'h0, 0);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
    //----------------------------------------------------------------------
    task test_buffered_read_request();
        $display("[REQ_WRITE_REQUEST_BUFFERING] buffered_read_request");
        drain_buffer();
        // Buffer a read request
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h200, 0, 128'h0, 0);
        idle_cycle();
        // Check buffer outputs read request
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not high for buffered read");
        if (o_write !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write not low for buffered read");
        if (o_addr !== 32'h200) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch for buffered read");
        // Accept and complete read
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Now wait for read data
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h1234, 1);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
    //----------------------------------------------------------------------
    task test_buffered_write_request();
        $display("[REQ_WRITE_REQUEST_BUFFERING] buffered_write_request");
        drain_buffer();
        // Already covered in write_request_with_buffer_space, but explicit test
        drive_and_wait(1, 1, 128'hDEAD, 16'hBE, 32'hEF, 0, 128'h0, 0);
        idle_cycle();
        if (o_wdata !== 128'hDEAD) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request o_wdata mismatch");
        if (o_be !== 16'hBE) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request o_be mismatch");
        if (o_addr !== 32'hEF) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request o_addr mismatch");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
    //----------------------------------------------------------------------
    task test_pop_buffered_request();
        $display("[REQ_BUFFER_POP_FORWARDING] pop_buffered_request");
        drain_buffer();
        // Push one entry, then pop
        drive_and_wait(1, 1, 128'h10, 16'h10, 32'h1000, 0, 128'h0, 0);
        idle_cycle();
        // Accept pops the entry
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Buffer should be empty now, check direct output on next request
        drive_and_wait(1, 1, 128'h20, 16'h20, 32'h2000, 0, 128'h0, 0);
        if (o_wdata !== 128'h20) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch after pop");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
    //----------------------------------------------------------------------
    task test_pop_with_multiple_buffered();
        $display("[REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered");
        drain_buffer();
        // Push two entries
        drive_and_wait(1, 1, 128'hAA, 16'hAA, 32'hAAA, 0, 128'h0, 0);
        idle_cycle();
        drive_and_wait(1, 1, 128'hBB, 16'hBB, 32'hBBB, 0, 128'h0, 0);
        idle_cycle();
        // Pop first
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Check second entry is now at output
        if (o_wdata !== 128'hBB) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch after first pop");
        if (o_be !== 16'hBB) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch after first pop");
        if (o_addr !== 32'hBBB) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch after first pop");
        // Pop second
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Buffer empty
        drive_and_wait(1, 1, 128'hCC, 16'hCC, 32'hCCC, 0, 128'h0, 0);
        if (o_wdata !== 128'hCC) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch after second pop");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
    //----------------------------------------------------------------------
    task test_simultaneous_push_pop();
        $display("[REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop");
        drain_buffer();
        // Push one entry first
        drive_and_wait(1, 1, 128'h50, 16'h50, 32'h500, 0, 128'h0, 0);
        idle_cycle();
        // Now simultaneously accept (pop) and push new request
        drive_and_wait(1, 1, 128'h60, 16'h60, 32'h600, 1, 128'h0, 0);
        idle_cycle();
        // Buffer should still have 1 entry (the new one). Check output.
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_valid not high after simultaneous push/pop");
        if (o_wdata !== 128'h60) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] o_wdata mismatch after simultaneous push/pop");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
    //----------------------------------------------------------------------
    task test_ack_owed_set();
        $display("[REQ_ACK_OWED_MANAGEMENT] ack_owed_set");
        drain_buffer();
        // Push a write request when o_ack is not asserted.
        // First, push one entry and do not accept.
        drive_and_wait(1, 1, 128'h70, 16'h70, 32'h700, 0, 128'h0, 0);
        idle_cycle();
        // Now push second entry. o_ack should be low because first not accepted.
        drive_and_wait(1, 1, 128'h80, 16'h80, 32'h800, 0, 128'h0, 0);
        // Check o_ack is low (ack owed set internally)
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack not low when pushing second write");
        idle_cycle();
        // Now pop first, ack owed should cause o_ack to assert later
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Pop second
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
    //----------------------------------------------------------------------
    task test_ack_owed_clear();
        $display("[REQ_ACK_OWED_MANAGEMENT] ack_owed_clear");
        drain_buffer();
        // Set ack owed by pushing second write while first not accepted
        drive_and_wait(1, 1, 128'h90, 16'h90, 32'h900, 0, 128'h0, 0);
        idle_cycle();
        drive_and_wait(1, 1, 128'hA0, 16'hA0, 32'hA00, 0, 128'h0, 0);
        idle_cycle();
        // Now accept first, ack owed should cause o_ack to assert on next cycle without new request
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        // Check o_ack is high (ack owed cleared)
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack not high when ack owed cleared");
        idle_cycle();
        // Pop second
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
    //----------------------------------------------------------------------
    task test_ack_direct_write();
        $display("[REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write");
        drain_buffer();
        // Direct write when buffer empty should assert o_ack
        drive_and_wait(1, 1, 128'hB0, 16'hB0, 32'hB00, 0, 128'h0, 0);
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] o_ack not high for direct write");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
    //----------------------------------------------------------------------
    task test_ack_read_data_valid();
        $display("[REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid");
        drain_buffer();
        // Direct read request
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'hC00, 0, 128'h0, 0);
        // o_ack should be low until read data valid
        if (o_ack !== 1'b0) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] o_ack not low before read data valid");
        // Accept the read request
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        // Now provide read data valid
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'hC0DE, 1);
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] o_ack not high when read data valid");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
    //----------------------------------------------------------------------
    task test_ack_owed_pop();
        $display("[REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop");
        drain_buffer();
        // This is essentially tested in ack_owed_clear, but explicit check
        drive_and_wait(1, 1, 128'hD0, 16'hD0, 32'hD00, 0, 128'h0, 0);
        idle_cycle();
        drive_and_wait(1, 1, 128'hE0, 16'hE0, 32'hE00, 0, 128'h0, 0);
        idle_cycle();
        // Accept first, o_ack should assert due to ack owed
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        if (o_ack !== 1'b1) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] o_ack not high for ack owed pop");
        idle_cycle();
        // Pop second
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
    //----------------------------------------------------------------------
    task test_valid_with_buffered();
        $display("[REQ_VALID_OUTPUT_CONTROL] valid_with_buffered");
        drain_buffer();
        // Push one entry
        drive_and_wait(1, 1, 128'hF0, 16'hF0, 32'hF00, 0, 128'h0, 0);
        idle_cycle();
        // o_valid should be high because buffer not empty
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not high with buffered request");
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
    //----------------------------------------------------------------------
    task test_valid_with_new_request();
        $display("[REQ_VALID_OUTPUT_CONTROL] valid_with_new_request");
        drain_buffer();
        // Buffer empty, new request
        drive_and_wait(1, 1, 128'h100, 16'h10, 32'h1000, 0, 128'h0, 0);
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not high with new request");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
    //----------------------------------------------------------------------
    task test_valid_suppressed_waiting_rdata();
        $display("[REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata");
        drain_buffer();
        // Start a read request
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1100, 0, 128'h0, 0);
        // Accept it
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        // Now waiting for rdata_valid. o_valid should be low.
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for rdata");
        // Provide rdata_valid
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h1234, 1);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_READ_DATA_FORWARDING] valid_zero_read_data
    //----------------------------------------------------------------------
    task test_valid_zero_read_data();
        $display("[REQ_READ_DATA_FORWARDING] valid_zero_read_data");
        drain_buffer();
        // Direct read, return zero data
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1200, 0, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        if (o_rdata !== 128'h0) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_rdata not zero");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
    //----------------------------------------------------------------------
    task test_valid_nonzero_read_data();
        $display("[REQ_READ_DATA_FORWARDING] valid_nonzero_read_data");
        drain_buffer();
        // Direct read, return non-zero data
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1300, 0, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'hDEADBEEFCAFEBABE, 1);
        if (o_rdata !== 128'hDEADBEEFCAFEBABE) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_rdata mismatch for non-zero data");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_BUSY_READING_STATE] busy_reading_set
    //----------------------------------------------------------------------
    task test_busy_reading_set();
        $display("[REQ_BUSY_READING_STATE] busy_reading_set");
        drain_buffer();
        // Valid read request output should set busy_reading_r
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1400, 0, 128'h0, 0);
        // Accept the read request
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        // Now try to start a write, should not be valid because busy_reading/wait_rdata_valid
        drive_and_wait(1, 1, 128'hFFFF, 16'hFF, 32'hFFFF, 0, 128'h0, 0);
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low while busy reading");
        // Complete read
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_BUSY_READING_STATE] busy_reading_clear
    //----------------------------------------------------------------------
    task test_busy_reading_clear();
        $display("[REQ_BUSY_READING_STATE] busy_reading_clear");
        drain_buffer();
        // After read completes, busy_reading should clear, allowing new requests
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1500, 0, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        // Now new request should be valid
        drive_and_wait(1, 1, 128'h1600, 16'h16, 32'h1600, 0, 128'h0, 0);
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after busy_reading cleared");
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
    //----------------------------------------------------------------------
    task test_wait_rdata_set();
        $display("[REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set");
        drain_buffer();
        // wait_rdata_valid set when valid read request accepted
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1700, 0, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        // o_valid should be low
        if (o_valid !== 1'b0) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not low when wait_rdata set");
        // Complete
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        idle_cycle();
        drain_buffer();
    endtask

    //----------------------------------------------------------------------
    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
    //----------------------------------------------------------------------
    task test_wait_rdata_clear();
        $display("[REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear");
        drain_buffer();
        // wait_rdata_valid cleared when rdata_valid arrives
        drive_and_wait(1, 0, 128'h0, 16'h0, 32'h1800, 0, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        drive_and_wait(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        // Now o_valid should be able to go high for new request
        drive_and_wait(1, 1, 128'h1900, 16'h19, 32'h1900, 0, 128'h0, 0);
        if (o_valid !== 1'b1) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not high after wait_rdata cleared");
        idle_cycle();
        drain_buffer();
    endtask

endmodule
