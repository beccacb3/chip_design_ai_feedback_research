`timescale 1ns / 1ps

module tb_REQ_09;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Timeout constant
    localparam int TIMEOUT_CYCLES = 100000;

    // Task to wait for charreceived to change with timeout
    task automatic wait_charreceived_change;
        logic current;
        int   cycle_count;
        current = charreceived;
        cycle_count = 0;
        while (charreceived == current) begin
            @(posedge clk);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_09] Timeout waiting for charreceived to change");
            end
        end
    endtask

    // Task to wait for buffempty to go high with timeout
    task automatic wait_buffempty_high;
        int cycle_count;
        cycle_count = 0;
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_09] Timeout waiting for buffempty to go high");
            end
        end
    endtask

    // Task to wait for transaction to complete by monitoring ss deassertion
    task automatic wait_ss_deassert;
        int cycle_count;
        cycle_count = 0;
        // Wait for ss to go low first (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_09] Timeout waiting for ss to assert (go low)");
            end
        end
        // Now wait for ss to go high (transaction end)
        cycle_count = 0;
        while (ss !== 1'b1) begin
            @(posedge clk);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_09] Timeout waiting for ss to deassert (go high)");
            end
        end
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        wait_buffempty_high();
        // Drive data and assert wr
        data_drive = value;
        data_oe = 1'b1;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a read operation
    task automatic do_read;
        rd = 1'b1;
        @(posedge clk);
        rd = 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for a transaction to complete (charreceived toggles)
    task automatic wait_transaction_complete;
        wait_charreceived_change;
    endtask

    // Task to reset the DUT
    task automatic reset_dut;
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to clear senderr if set
    task automatic clear_senderr;
        if (senderr) begin
            res_senderr = 1'b1;
            @(posedge clk);
            res_senderr = 1'b0;
            @(posedge clk);
        end
    endtask

    // Initialization
    initial begin
        // Declare all local variables at the top of the block
        logic prev_charreceived;
        int   charreceived_toggle_count;
        int   i;

        // Initialize signals
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'd1;  // Use non-zero prescaler for proper clock generation
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_drive = 0;
        data_oe = 1'b0;

        // Apply reset
        reset_dut();

        // ============================================
        // Test 1: char_received_toggle
        // Description: On word completion, the producer flag (charreceived)
        // toggles to indicate a new character is available.
        // ============================================
        $display("Test 1: char_received_toggle");
        prev_charreceived = charreceived;
        charreceived_toggle_count = 0;

        // Write first byte
        do_write(8'hA5);
        // Wait for transaction to complete
        wait_transaction_complete();
        // Check that charreceived toggled
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after first transaction");
        end
        charreceived_toggle_count++;
        prev_charreceived = charreceived;
        $display("  charreceived toggled after first transaction (count=%0d)", charreceived_toggle_count);

        // Write second byte
        do_write(8'h5A);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after second transaction");
        end
        charreceived_toggle_count++;
        prev_charreceived = charreceived;
        $display("  charreceived toggled after second transaction (count=%0d)", charreceived_toggle_count);

        // ============================================
        // Test 2: completion_with_unread_character
        // Description: If a previous character is still pending (not read),
        // a new word completion should NOT toggle charreceived again.
        // The flag should remain in its current state until read.
        // ============================================
        $display("Test 2: completion_with_unread_character");

        // Write a byte but do NOT read it
        do_write(8'h3C);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle for pending character");
        end
        prev_charreceived = charreceived;
        $display("  First character received, charreceived toggled");

        // Now write another byte while the first is still unread
        do_write(8'hC3);
        wait_transaction_complete();
        // charreceived should NOT toggle because previous character is still pending
        if (charreceived != prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled when previous character was still pending");
        end
        $display("  Second character completed, charreceived did NOT toggle (previous pending)");

        // ============================================
        // Test 3: read_acknowledges_pending_character
        // Description: A read event acknowledges a pending character by
        // toggling the consumer flag. After reading, the pending character
        // is consumed. The next write completion should then toggle
        // charreceived again because no character is pending.
        // ============================================
        $display("Test 3: read_acknowledges_pending_character");

        // Read the first pending character (consumer acknowledges)
        do_read();
        // After read, the consumer flag toggles internally.
        // charreceived (producer flag) should NOT toggle on read.
        // It should remain in its current state.
        // We verify this indirectly: after consuming the pending character,
        // a new write should toggle charreceived.
        $display("  Read performed to acknowledge pending character");

        // Now write a new byte - charreceived should toggle because
        // the previous character was consumed by the read
        prev_charreceived = charreceived;
        do_write(8'hAA);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after write following read acknowledge");
        end
        $display("  After read acknowledge, new write toggled charreceived");

        // Read the second pending character (from the back-to-back writes)
        do_read();
        $display("  Read performed to acknowledge second pending character");

        // Write again - should toggle
        prev_charreceived = charreceived;
        do_write(8'hBB);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after second write following read");
        end
        $display("  After second read acknowledge, new write toggled charreceived");

        // ============================================
        // Test 4: Verify no spurious toggles on empty read
        // Description: Reading when no character is pending should not
        // cause charreceived to toggle.
        // ============================================
        $display("Test 4: read_when_no_pending_character");

        // Read the last character to clear pending state
        do_read();
        $display("  Read to clear pending character");

        // Ensure buffer is empty and no character pending
        // Read again - should not toggle charreceived
        prev_charreceived = charreceived;
        do_read();
        if (charreceived != prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled on read with no pending character");
        end
        $display("  Read with no pending character did not toggle charreceived");

        // ============================================
        // Test 5: Multiple write-read sequences
        // Description: Verify correct toggling behavior over multiple
        // write-read cycles. charreceived toggles on each write completion
        // when no character is pending.
        // ============================================
        $display("Test 5: multiple_write_read_sequences");

        for (i = 0; i < 4; i++) begin
            // Write
            prev_charreceived = charreceived;
            do_write(8'(i));
            wait_transaction_complete();
            if (charreceived == prev_charreceived) begin
                $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on write in sequence %0d", i);
            end
            // Read to acknowledge
            do_read();
            $display("  Sequence %0d: write toggled charreceived, read acknowledged", i);
        end
        $display("  Multiple write-read sequences passed");

        // ============================================
        // Test 6: Back-to-back writes without reads
        // Description: Write multiple bytes without reading any.
        // charreceived should toggle only on the first completion.
        // ============================================
        $display("Test 6: back_to_back_writes_without_reads");

        // Write first byte
        do_write(8'h11);
        wait_transaction_complete();
        prev_charreceived = charreceived;
        $display("  First write completed, charreceived toggled");

        // Write second byte without reading first
        do_write(8'h22);
        wait_transaction_complete();
        if (charreceived != prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled on second back-to-back write without read");
        end
        $display("  Second write completed, charreceived did NOT toggle (previous pending)");

        // Write third byte without reading
        do_write(8'h33);
        wait_transaction_complete();
        if (charreceived != prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled on third back-to-back write without read");
        end
        $display("  Third write completed, charreceived did NOT toggle (previous pending)");

        // Now read all three - each read acknowledges a pending character
        for (i = 0; i < 3; i++) begin
            do_read();
            $display("  Read %0d acknowledged pending character", i);
        end

        // After all reads, a new write should toggle charreceived
        prev_charreceived = charreceived;
        do_write(8'h44);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on write after all reads");
        end
        $display("  After all reads, new write toggled charreceived correctly");

        // ============================================
        // Test 7: Reset behavior
        // Description: After reset, charreceived should be stable and
        // new transactions should toggle correctly.
        // ============================================
        $display("Test 7: reset_behavior");

        reset_dut();
        prev_charreceived = charreceived;

        // Write and verify toggle
        do_write(8'hFF);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reset and write");
        end
        $display("  After reset, charreceived toggles correctly on new transaction");

        // Read to acknowledge
        do_read();
        $display("  After reset, read acknowledged character");

        // Write again - should toggle
        prev_charreceived = charreceived;
        do_write(8'hEE);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on second write after reset");
        end
        $display("  After reset, second write toggles charreceived correctly");

        // ============================================
        // Test 8: charreceived does not toggle on read
        // Description: Explicitly verify that charreceived (producer flag)
        // does NOT toggle when a read is performed. The read toggles the
        // internal consumer flag, not the producer flag.
        // ============================================
        $display("Test 8: charreceived_does_not_toggle_on_read");

        // Read to acknowledge current character
        do_read();
        $display("  Read to clear pending state");

        // Write a new character
        do_write(8'h55);
        wait_transaction_complete();
        prev_charreceived = charreceived;
        $display("  Write completed, charreceived toggled");

        // Now read - charreceived should NOT toggle
        do_read();
        if (charreceived != prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled on read (producer flag should not toggle on read)");
        end
        $display("  Read did not toggle charreceived (producer flag stable)");

        // After read, a new write should toggle charreceived
        prev_charreceived = charreceived;
        do_write(8'h66);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on write after read");
        end
        $display("  After read, new write toggled charreceived");

        $display("PASS: [REQ_09]");
        $finish;
    end

endmodule
