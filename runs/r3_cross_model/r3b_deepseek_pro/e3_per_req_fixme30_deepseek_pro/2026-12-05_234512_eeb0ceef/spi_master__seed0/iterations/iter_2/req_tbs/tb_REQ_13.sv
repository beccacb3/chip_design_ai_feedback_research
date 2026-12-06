`timescale 1ns / 1ps

module tb_REQ_13;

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

    // Task to drive data onto the bidirectional bus
    task drive_data;
        input logic [WORD_LEN-1:0] value;
        data_drive = value;
        data_oe = 1'b1;
    endtask

    // Task to release the data bus
    task release_data;
        data_oe = 1'b0;
        data_drive = '0;
    endtask

    // Task to perform a complete SPI write transaction
    task spi_write;
        input logic [WORD_LEN-1:0] tx_data;
        begin
            // Wait until buffer is empty
            while (buffempty !== 1'b1) @(posedge clk);
            
            // Drive data and assert write
            drive_data(tx_data);
            wr = 1'b1;
            @(posedge clk);
            wr = 1'b0;
            release_data();
            
            // Wait for transaction to complete (ss goes high after transmission)
            while (ss !== 1'b1) @(posedge clk);
        end
    endtask

    // Task to read received data
    task spi_read;
        output logic [WORD_LEN-1:0] rx_data;
        begin
            rd = 1'b1;
            @(posedge clk);
            rx_data = data;
            rd = 1'b0;
        end
    endtask

    // Task to reset the DUT
    task reset_dut;
        begin
            rst = 1'b1;
            repeat(5) @(posedge clk);
            rst = 1'b0;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task to clear senderr
    task clear_senderr;
        begin
            res_senderr = 1'b1;
            @(posedge clk);
            res_senderr = 1'b0;
        end
    endtask

    // Main test procedure
    initial begin
        // Local variables
        logic [WORD_LEN-1:0] rx_data;
        integer i;

        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b001;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;

        // Apply reset
        reset_dut();

        // ============================================
        // REQ_13: Character received output verification
        // ============================================
        $display("=== Starting REQ_13 Verification ===");

        // Test 1: Verify charreceived is low after reset (no pending character)
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after reset, got %b", charreceived);
        end
        $display("PASS: charreceived is 0 after reset (no pending character)");

        // Test 2: Verify charreceived goes high after a complete SPI transaction
        // Send first byte
        spi_write(8'hA5);
        
        // After transaction completes, charreceived should be high
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after first transaction, got %b", charreceived);
        end
        $display("PASS: charreceived is 1 after first transaction (character pending)");

        // Test 3: Verify charreceived stays high until read
        repeat(10) @(posedge clk);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should remain 1 before read, got %b", charreceived);
        end
        $display("PASS: charreceived remains 1 before read (character still pending)");

        // Test 4: Read the received character and verify charreceived toggles
        spi_read(rx_data);
        
        // After read, charreceived should toggle back to 0
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read, got %b", charreceived);
        end
        $display("PASS: charreceived is 0 after read (no pending character)");

        // Test 5: Multiple transactions - verify toggling behavior
        // Send second byte
        spi_write(8'h5A);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after second transaction, got %b", charreceived);
        end
        $display("PASS: charreceived is 1 after second transaction");

        // Read second byte
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after second read, got %b", charreceived);
        end
        $display("PASS: charreceived is 0 after second read");

        // Test 6: Send third byte
        spi_write(8'h3C);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after third transaction, got %b", charreceived);
        end
        $display("PASS: charreceived is 1 after third transaction");

        // Read third byte
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after third read, got %b", charreceived);
        end
        $display("PASS: charreceived is 0 after third read");

        // Test 7: Verify charreceived toggles correctly with back-to-back transactions
        // Send fourth byte
        spi_write(8'hC3);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after fourth transaction, got %b", charreceived);
        end
        
        // Send fifth byte without reading fourth (buffer should be full, but charreceived should remain 1)
        // Wait for buffer to be empty
        while (buffempty !== 1'b1) @(posedge clk);
        drive_data(8'h99);
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        release_data();
        while (ss !== 1'b1) @(posedge clk);
        
        // charreceived should still be 1 (XOR of flags indicates pending character)
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should remain 1 after back-to-back transactions, got %b", charreceived);
        end
        $display("PASS: charreceived remains 1 after back-to-back transactions");

        // Read fourth byte
        spi_read(rx_data);
        // charreceived should still be 1 because there's still a pending character
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after reading first of two pending characters, got %b", charreceived);
        end
        $display("PASS: charreceived is 1 after reading first pending character");

        // Read fifth byte
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after reading all pending characters, got %b", charreceived);
        end
        $display("PASS: charreceived is 0 after reading all pending characters");

        // Test 8: Verify charreceived behavior with different SPI modes
        // Test with mode 1
        mode = 2'b01;
        spi_write(8'h0F);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after transaction in mode 1, got %b", charreceived);
        end
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read in mode 1, got %b", charreceived);
        end
        $display("PASS: charreceived works correctly in mode 1");

        // Test with mode 2
        mode = 2'b10;
        spi_write(8'hF0);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after transaction in mode 2, got %b", charreceived);
        end
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read in mode 2, got %b", charreceived);
        end
        $display("PASS: charreceived works correctly in mode 2");

        // Test with mode 3
        mode = 2'b11;
        spi_write(8'h55);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after transaction in mode 3, got %b", charreceived);
        end
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read in mode 3, got %b", charreceived);
        end
        $display("PASS: charreceived works correctly in mode 3");

        // Test 9: Verify charreceived with LSB first
        lsbfirst = 1'b1;
        spi_write(8'hAA);
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after transaction with LSB first, got %b", charreceived);
        end
        spi_read(rx_data);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read with LSB first, got %b", charreceived);
        end
        $display("PASS: charreceived works correctly with LSB first");

        // Test 10: Verify charreceived doesn't change on read when no character pending
        // Ensure no pending character
        if (charreceived !== 1'b0) begin
            // Read any remaining data
            while (charreceived === 1'b1) begin
                spi_read(rx_data);
            end
        end
        
        // Attempt read when no character is pending
        rd = 1'b1;
        @(posedge clk);
        rd = 1'b0;
        
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should remain 0 after read with no pending character, got %b", charreceived);
        end
        $display("PASS: charreceived remains 0 after read with no pending character");

        // Test 11: Verify charreceived toggles correctly through multiple read/write cycles
        for (i = 0; i < 5; i = i + 1) begin
            spi_write(8'(i));
            if (charreceived !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] charreceived should be 1 after write in cycle %0d, got %b", i, charreceived);
            end
            spi_read(rx_data);
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] charreceived should be 0 after read in cycle %0d, got %b", i, charreceived);
            end
        end
        $display("PASS: charreceived toggles correctly through 5 read/write cycles");

        // All tests passed
        $display("=== REQ_13 Verification Complete ===");
        $display("PASS: [REQ_13]");
        $finish;
    end

    // Timeout protection
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_13] Timeout - simulation did not complete within expected time");
    end

endmodule
