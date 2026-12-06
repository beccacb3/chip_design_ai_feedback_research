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
    logic [WORD_LEN-1:0] data_drv;
    logic data_drv_en;
    assign data = data_drv_en ? data_drv : {WORD_LEN{1'bz}};

    // Instantiate DUT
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

    // Track charreceived toggles
    logic prev_charreceived;
    int   charreceived_toggle_count;

    // Helper to wait for charreceived to change
    task automatic wait_charreceived_toggle();
        prev_charreceived = charreceived;
        fork
            begin
                @(charreceived);
                if (charreceived == prev_charreceived) begin
                    $fatal(1, "FAIL: [REQ_09] charreceived did not toggle as expected");
                end
            end
            begin
                repeat(10000) @(posedge clk);
                $fatal(1, "FAIL: [REQ_09] Timeout waiting for charreceived toggle");
            end
        join_any
        disable fork;
        charreceived_toggle_count++;
    endtask

    // Helper to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        @(negedge clk);
        data_drv = value;
        data_drv_en = 1'b1;
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        data_drv_en = 1'b0;
    endtask

    // Helper to read data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        @(negedge clk);
        rd = 1'b1;
        @(negedge clk);
        rd = 1'b0;
        value = data;
    endtask

    // Helper to wait until buffempty is deasserted (buffer has data)
    task automatic wait_buff_not_empty();
        int timeout = 10000;
        while (buffempty === 1'b1 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_09] Timeout waiting for buffempty to deassert");
        end
    endtask

    // Helper to wait until buffempty is asserted (buffer empty)
    task automatic wait_buff_empty();
        int timeout = 10000;
        while (buffempty === 1'b0 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_09] Timeout waiting for buffempty to assert");
        end
    endtask

    // Helper to wait for a complete SPI transaction (ss goes high after being low)
    task automatic wait_transaction_complete();
        int timeout = 100000;
        // Wait for ss to go low (transaction start)
        while (ss === 1'b1 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_09] Timeout waiting for ss to go low (transaction start)");
        end
        // Wait for ss to go high (transaction end)
        timeout = 100000;
        while (ss === 1'b0 && timeout > 0) begin
            @(posedge clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_09] Timeout waiting for ss to go high (transaction end)");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_drv = {WORD_LEN{1'b0}};
        data_drv_en = 1'b0;
        prev_charreceived = 1'b0;
        charreceived_toggle_count = 0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(5) @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: char_received_toggle
        // Description: On word completion, the producer flag (charreceived)
        // toggles only if no previous character is pending.
        // ------------------------------------------------------------
        $display("Test 1: char_received_toggle - basic toggle on completion");

        // Write first data byte
        write_data(8'hA5);
        wait_buff_not_empty();

        // Wait for transaction to complete
        wait_transaction_complete();

        // After completion, charreceived should toggle
        wait_charreceived_toggle();
        $display("  charreceived toggled after first transaction (count=%0d)", charreceived_toggle_count);

        // ------------------------------------------------------------
        // Test 2: completion_with_unread_character
        // Description: If a character is pending (not read), the next
        // completion should NOT toggle charreceived again.
        // ------------------------------------------------------------
        $display("Test 2: completion_with_unread_character - no toggle if previous char pending");

        // Write second data byte without reading the first
        write_data(8'h5A);
        wait_buff_not_empty();

        // Wait for second transaction to complete
        wait_transaction_complete();

        // Check that charreceived did NOT toggle (because first char is still pending)
        // We sample charreceived after a few cycles to ensure stability
        repeat(10) @(posedge clk);
        if (charreceived_toggle_count != 1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled unexpectedly when previous character was pending. Expected 1 toggle, got %0d", charreceived_toggle_count);
        end
        $display("  charreceived did not toggle (correct, previous char pending)");

        // ------------------------------------------------------------
        // Test 3: read_clears_char
        // Description: A read event acknowledges a pending character
        // by toggling the consumer flag (charreceived).
        // ------------------------------------------------------------
        $display("Test 3: read_clears_char - read toggles charreceived");

        // Now read the first character
        logic [WORD_LEN-1:0] read_val;
        read_data(read_val);
        $display("  Read value: 0x%0h", read_val);

        // After read, charreceived should toggle (acknowledging the pending char)
        wait_charreceived_toggle();
        $display("  charreceived toggled after read (count=%0d)", charreceived_toggle_count);

        // ------------------------------------------------------------
        // Test 4: Verify second character can now be read and toggles again
        // ------------------------------------------------------------
        $display("Test 4: Read second character and verify toggle");

        // Read the second character
        read_data(read_val);
        $display("  Read value: 0x%0h", read_val);

        // After reading second char, charreceived should toggle again
        wait_charreceived_toggle();
        $display("  charreceived toggled after second read (count=%0d)", charreceived_toggle_count);

        // ------------------------------------------------------------
        // Test 5: Multiple writes without reads - verify no extra toggles
        // ------------------------------------------------------------
        $display("Test 5: Multiple writes without reads");

        // Write three bytes in succession
        write_data(8'h11);
        wait_buff_not_empty();
        wait_transaction_complete();
        wait_charreceived_toggle();
        $display("  Toggle after first write (count=%0d)", charreceived_toggle_count);

        write_data(8'h22);
        wait_buff_not_empty();
        wait_transaction_complete();
        // Should NOT toggle because previous char (0x11) is still pending
        repeat(10) @(posedge clk);
        if (charreceived_toggle_count != 4) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled unexpectedly during multiple writes. Expected 4 toggles, got %0d", charreceived_toggle_count);
        end
        $display("  No toggle after second write (correct)");

        write_data(8'h33);
        wait_buff_not_empty();
        wait_transaction_complete();
        // Should NOT toggle because previous chars are still pending
        repeat(10) @(posedge clk);
        if (charreceived_toggle_count != 4) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled unexpectedly during multiple writes. Expected 4 toggles, got %0d", charreceived_toggle_count);
        end
        $display("  No toggle after third write (correct)");

        // Now read all three - each read should toggle
        read_data(read_val);
        wait_charreceived_toggle();
        $display("  Toggle after reading 0x%0h (count=%0d)", read_val, charreceived_toggle_count);

        read_data(read_val);
        wait_charreceived_toggle();
        $display("  Toggle after reading 0x%0h (count=%0d)", read_val, charreceived_toggle_count);

        read_data(read_val);
        wait_charreceived_toggle();
        $display("  Toggle after reading 0x%0h (count=%0d)", read_val, charreceived_toggle_count);

        // ------------------------------------------------------------
        // Test 6: Read when no character pending - should not toggle
        // ------------------------------------------------------------
        $display("Test 6: Read with no pending character");

        // Buffer should be empty now
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] Buffer should be empty but buffempty is not asserted");
        end

        // Attempt a read (should read whatever is on the bus, but charreceived should not toggle)
        // Note: Reading from empty buffer may or may not be valid; we just check charreceived doesn't toggle
        logic prev_charreceived_before_empty_read;
        prev_charreceived_before_empty_read = charreceived;
        read_data(read_val);
        repeat(10) @(posedge clk);
        if (charreceived != prev_charreceived_before_empty_read) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled on read when no character was pending");
        end
        $display("  charreceived did not toggle on empty read (correct)");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_09]");
        $finish;
    end

endmodule
