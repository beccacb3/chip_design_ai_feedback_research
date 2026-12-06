`timescale 1ns / 1ps

module tb_REQ_01;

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

    // Bidirectional data bus control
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
    task apply_reset;
        begin
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;
        end
    endtask

    // Task to check initial state after reset
    task check_reset_state;
        begin
            // Check buffempty is high (buffer empty)
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, buffempty expected 1, got %b", buffempty);
            end

            // Check ss is high (slave not selected)
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, ss expected 1, got %b", ss);
            end

            // Check senderr is low
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset, senderr expected 0, got %b", senderr);
            end

            // Check charreceived is low
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset, charreceived expected 0, got %b", charreceived);
            end

            // Check sck is in idle state (depends on mode, default mode=0 => sck=0)
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset with mode=0, sck expected 0, got %b", sck);
            end

            // Check mosi is high (idle state)
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset, mosi expected 1, got %b", mosi);
            end
        end
    endtask

    // Task to drive a write operation
    task do_write(input [WORD_LEN-1:0] value);
        begin
            @(negedge clk);
            data_drive = value;
            data_oe = 1;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);
        end
    endtask

    // Task to drive a read operation
    task do_read;
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
            @(posedge clk);
        end
    endtask

    // Task to wait for charreceived pulse
    task wait_charreceived;
        begin
            while (charreceived !== 1'b1) begin
                @(posedge clk);
            end
            // Wait one more cycle to ensure charreceived goes low
            @(posedge clk);
        end
    endtask

    // Task to complete a full SPI transaction (write, wait, read)
    task complete_transaction(input [WORD_LEN-1:0] tx_data, output [WORD_LEN-1:0] rx_data);
        begin
            do_write(tx_data);
            wait_charreceived;
            do_read;
            rx_data = data;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_drive = 0;
        data_oe = 0;

        // Apply reset
        apply_reset;

        // Test 1: Check state immediately after reset (reset_active)
        $display("Test 1: Checking state after reset");
        check_reset_state;

        // Test 2: Verify reset_released - module is operational
        $display("Test 2: Verifying module operational after reset release");
        begin
            automatic logic [WORD_LEN-1:0] rx_data;
            // Perform a simple transaction to verify functionality
            complete_transaction(8'hA5, rx_data);
            if (rx_data !== 8'h00) begin
                // MISO was 0, so received data should be 0
                $fatal(1, "FAIL: [REQ_01] After reset, first transaction received data expected 0, got %h", rx_data);
            end
        end

        // Test 3: Apply reset during active transaction
        $display("Test 3: Reset during active transaction");
        begin
            automatic logic [WORD_LEN-1:0] rx_data;
            // Start a transaction
            @(negedge clk);
            data_drive = 8'h5A;
            data_oe = 1;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);

            // Wait a few cycles to ensure transaction is in progress
            repeat(3) @(posedge clk);

            // Apply reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;

            // Check that state is reset
            check_reset_state;
        end

        // Test 4: Reset clears internal buffers and flags
        $display("Test 4: Reset clears buffers and flags");
        begin
            automatic logic [WORD_LEN-1:0] rx_data;
            // Complete a transaction to set some internal state
            complete_transaction(8'h3C, rx_data);

            // Apply reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;

            // Verify buffempty is set (buffer cleared)
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset following transaction, buffempty expected 1, got %b", buffempty);
            end

            // Verify senderr is cleared
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset following transaction, senderr expected 0, got %b", senderr);
            end

            // Verify charreceived is cleared
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset following transaction, charreceived expected 0, got %b", charreceived);
            end
        end

        // Test 5: Reset with different mode settings
        $display("Test 5: Reset with mode=3");
        begin
            mode = 2'b11;
            lsbfirst = 1;
            prescaller = 3'b101;

            // Apply reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;

            // Check basic reset state
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset with mode=3, buffempty expected 1, got %b", buffempty);
            end
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset with mode=3, ss expected 1, got %b", ss);
            end
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset with mode=3, senderr expected 0, got %b", senderr);
            end

            // For mode=3 (CPOL=1, CPHA=1), sck idle state should be 1
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] After reset with mode=3, sck expected 1, got %b", sck);
            end
        end

        // Test 6: Multiple resets in sequence
        $display("Test 6: Multiple resets");
        begin
            // First reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;
            check_reset_state;

            // Do a transaction
            automatic logic [WORD_LEN-1:0] rx_data;
            complete_transaction(8'hFF, rx_data);

            // Second reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;
            check_reset_state;

            // Third reset immediately
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;
            check_reset_state;
        end

        // Test 7: Reset while senderr is set
        $display("Test 7: Reset clears senderr");
        begin
            // Cause senderr by writing when buffer is not empty
            @(negedge clk);
            data_drive = 8'hAA;
            data_oe = 1;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);

            // Try another write immediately (buffer should be full)
            @(negedge clk);
            data_drive = 8'hBB;
            data_oe = 1;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);

            // Check senderr is set
            if (senderr !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] senderr expected 1 after write to full buffer, got %b", senderr);
            end

            // Apply reset
            rst = 1;
            repeat(4) @(posedge clk);
            rst = 0;

            // Verify senderr is cleared
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] After reset, senderr expected 0, got %b", senderr);
            end
        end

        // All tests passed
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
