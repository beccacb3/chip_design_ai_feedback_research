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
    task automatic apply_reset;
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
    task automatic wait_charreceived;
        while (charreceived !== 1'b1) begin
            @(posedge clk);
        end
    endtask

    // Task to wait for charreceived to go low
    task automatic wait_charreceived_low;
        while (charreceived !== 1'b0) begin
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

    // Main test sequence
    initial begin
        // Local variables
        logic [WORD_LEN-1:0] rx_val;
        logic charreceived_val;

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

        // Apply reset once at the beginning
        apply_reset();

        // Configure DUT for fastest operation (prescaler=0 -> div by 2)
        prescaller <= 3'd0;
        lsbfirst <= 1'b0; // MSB first
        mode <= 2'b00;    // SPI mode 0

        // =============================================
        // Test 1: no_char_pending after reset
        // After reset, charreceived should be low.
        // =============================================
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] After reset, charreceived expected 0, got %d", charreceived_val);
        end

        // =============================================
        // Test 2: char_pending after write, no read
        // After a transaction completes, charreceived should be high.
        // =============================================
        write_data(8'hA5);
        wait_charreceived();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] After reception, charreceived expected 1, got %d", charreceived_val);
        end

        // =============================================
        // Test 3: no_char_pending after read
        // After reading the pending character, charreceived should go low.
        // =============================================
        read_data(rx_val);
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] After read, charreceived expected 0, got %d", charreceived_val);
        end

        // =============================================
        // Test 4: Multiple transactions to verify XOR toggling
        // charreceived is XOR of two internal flags.
        // Each new character reception toggles one flag;
        // each read toggles the other.
        // Sequence: write->high, read->low, write->high, read->low, ...
        // =============================================

        // Transaction 1
        write_data(8'h11);
        wait_charreceived();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] Txn1 reception: charreceived expected 1, got %d", charreceived_val);
        end
        read_data(rx_val);
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] Txn1 after read: charreceived expected 0, got %d", charreceived_val);
        end

        // Transaction 2
        write_data(8'h22);
        wait_charreceived();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] Txn2 reception: charreceived expected 1, got %d", charreceived_val);
        end
        read_data(rx_val);
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] Txn2 after read: charreceived expected 0, got %d", charreceived_val);
        end

        // Transaction 3
        write_data(8'h44);
        wait_charreceived();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] Txn3 reception: charreceived expected 1, got %d", charreceived_val);
        end
        read_data(rx_val);
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] Txn3 after read: charreceived expected 0, got %d", charreceived_val);
        end

        // =============================================
        // Test 5: Back-to-back writes without intermediate read
        // Two consecutive writes toggle the reception flag twice,
        // so charreceived returns to 0 after the second write.
        // After first read, flags differ -> charreceived = 1.
        // After second read, flags equal again -> charreceived = 0.
        // =============================================

        // First write
        write_data(8'hAA);
        wait_charreceived();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] Back2back: after 1st write, charreceived expected 1, got %d", charreceived_val);
        end

        // Second write without reading first
        write_data(8'hBB);
        // After second reception, charreceivedp toggles back to 0.
        // Both internal flags are now 0, so charreceived = 0.
        // Wait for the SPI transaction to complete and charreceived to settle.
        // Since charreceived goes to 0, we wait for it to go low.
        wait_charreceived_low();
        charreceived_val = charreceived;
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] Back2back: after 2nd write, charreceived expected 0, got %d", charreceived_val);
        end

        // First read
        read_data(rx_val);
        charreceived_val = charreceived;
        // After one read, charreceivedn toggles to 1, flags differ -> charreceived = 1
        if (charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] Back2back: after 1st read, charreceived expected 1, got %d", charreceived_val);
        end

        // Second read
        read_data(rx_val);
        charreceived_val = charreceived;
        // After second read, charreceivedn toggles back to 0, flags equal -> charreceived = 0
        if (charreceived_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] Back2back: after 2nd read, charreceived expected 0, got %d", charreceived_val);
        end

        $display("PASS: [REQ_13]");
        $finish;
    end

endmodule
