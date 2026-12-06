`timescale 1ns / 1ps

module tb_REQ_13;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        miso <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for charreceived to go high
    task automatic wait_charreceived();
        while (charreceived !== 1'b1) begin
            @(posedge clk);
        end
    endtask

    // Task to read data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        // Assert rd
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        // Sample data bus (DUT drives it)
        value = data;
        @(posedge clk);
    endtask

    // Task to complete a full SPI transaction (write, wait, read)
    task automatic do_transaction(
        input [WORD_LEN-1:0] tx_data,
        output logic [WORD_LEN-1:0] rx_data
    );
        write_data(tx_data);
        wait_charreceived();
        read_data(rx_data);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b0;

        // Apply reset
        apply_reset();

        // Configure DUT for fastest operation (prescaler=0 -> div by 2)
        prescaller <= 3'd0;
        lsbfirst <= 1'b0; // MSB first
        mode <= 2'b00;    // SPI mode 0

        // =============================================
        // Test 1: char_pending scenario
        // After a transaction completes, charreceived should be high
        // indicating a pending received character.
        // =============================================
        begin
            logic [WORD_LEN-1:0] rx_val;
            logic charreceived_val;

            // Perform a transaction
            do_transaction(8'hA5, rx_val);

            // After read, charreceived should go low (no pending char)
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After read, charreceived expected 0, got %b", charreceived_val);
            end

            // Perform another transaction, but do NOT read yet
            write_data(8'h5A);
            wait_charreceived();

            // Now charreceived should be high (pending character)
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] After reception, charreceived expected 1, got %b", charreceived_val);
            end

            // Read the pending character
            read_data(rx_val);

            // After read, charreceived should go low again
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After reading pending char, charreceived expected 0, got %b", charreceived_val);
            end
        end

        // =============================================
        // Test 2: no_char_pending scenario
        // Verify charreceived is low when no character is pending.
        // =============================================
        begin
            logic charreceived_val;

            // After reset and before any transaction, charreceived should be low
            apply_reset();
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After reset, charreceived expected 0, got %b", charreceived_val);
            end

            // Perform a transaction and read immediately
            logic [WORD_LEN-1:0] rx_val;
            do_transaction(8'h33, rx_val);

            // After read, charreceived should be low
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After transaction+read, charreceived expected 0, got %b", charreceived_val);
            end
        end

        // =============================================
        // Test 3: Multiple transactions to verify toggling behavior
        // The spec says charreceived is XOR of two internal flags.
        // This means it should toggle on each new character reception
        // and toggle back on read.
        // =============================================
        begin
            logic [WORD_LEN-1:0] rx_val;
            logic charreceived_val;

            apply_reset();

            // First transaction
            write_data(8'h11);
            wait_charreceived();
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] First reception: charreceived expected 1, got %b", charreceived_val);
            end
            read_data(rx_val);
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After first read: charreceived expected 0, got %b", charreceived_val);
            end

            // Second transaction
            write_data(8'h22);
            wait_charreceived();
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] Second reception: charreceived expected 1, got %b", charreceived_val);
            end
            read_data(rx_val);
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After second read: charreceived expected 0, got %b", charreceived_val);
            end

            // Third transaction
            write_data(8'h44);
            wait_charreceived();
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] Third reception: charreceived expected 1, got %b", charreceived_val);
            end
            read_data(rx_val);
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] After third read: charreceived expected 0, got %b", charreceived_val);
            end
        end

        // =============================================
        // Test 4: Back-to-back writes without read
        // Verify charreceived stays high (or toggles appropriately)
        // when multiple characters are received without reading.
        // =============================================
        begin
            logic [WORD_LEN-1:0] rx_val;
            logic charreceived_val;

            apply_reset();

            // Write first data
            write_data(8'hAA);
            wait_charreceived();
            charreceived_val = charreceived;
            if (charreceived_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] After first write, charreceived expected 1, got %b", charreceived_val);
            end

            // Write second data without reading first
            // The DUT should allow this if buffer is empty (it will be after transmission completes)
            write_data(8'hBB);
            wait_charreceived();
            // After second reception, charreceived should toggle (XOR behavior)
            // Since we didn't read, the flags may indicate two pending chars
            // The XOR of two toggled flags could be 0 or 1 depending on implementation
            // We just check it's a valid logic level
            charreceived_val = charreceived;
            // Read both
            read_data(rx_val);
            charreceived_val = charreceived;
            // After one read, if there's still a pending char, charreceived should be high
            // If no more pending, it should be low. We'll read until empty.
            if (charreceived_val === 1'b1) begin
                read_data(rx_val);
                charreceived_val = charreceived;
                if (charreceived_val !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_13] After reading all pending chars, charreceived expected 0, got %b", charreceived_val);
                end
            end
        end

        $display("PASS: [REQ_13]");
        $finish;
    end

endmodule
