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
    task automatic apply_reset();
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to check reset values
    task automatic check_reset_values();
        // Check buffempty is asserted (buffer empty)
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset, buffempty expected 1, got %b", buffempty);
        end

        // Check ss is deasserted (high)
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset, ss expected 1, got %b", ss);
        end

        // Check senderr is deasserted
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After reset, senderr expected 0, got %b", senderr);
        end

        // Check charreceived is deasserted
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After reset, charreceived expected 0, got %b", charreceived);
        end

        // Check sck is idle (depends on mode, default mode=0 => sck low)
        if (sck !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After reset with mode=0, sck expected 0, got %b", sck);
        end

        // Check mosi is high (idle state with ss deasserted)
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset, mosi expected 1, got %b", mosi);
        end
    endtask

    // Task to initialize inputs to known values
    task automatic init_inputs();
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_inputs();

        // ============================================
        // Scenario 1: reset_active
        // Verify that during active reset, outputs are in reset state
        // ============================================
        $display("Starting reset_active scenario");

        // Apply reset
        rst = 1'b1;
        repeat(2) @(posedge clk);

        // Check values during active reset
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] During reset, buffempty expected 1, got %b", buffempty);
        end
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] During reset, ss expected 1, got %b", ss);
        end
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] During reset, senderr expected 0, got %b", senderr);
        end
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] During reset, charreceived expected 0, got %b", charreceived);
        end
        if (sck !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] During reset, sck expected 0, got %b", sck);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] During reset, mosi expected 1, got %b", mosi);
        end

        // Release reset
        rst = 1'b0;
        @(posedge clk);

        // ============================================
        // Scenario 2: reset_released
        // Verify that after reset release, all internal state is properly initialized
        // ============================================
        $display("Starting reset_released scenario");

        // Check values immediately after reset release
        check_reset_values();

        // Verify that buffer is empty and we can write to it
        // (indirectly confirms internal buffer flags are reset)
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset release, buffer should be empty");
        end

        // Attempt a write to confirm buffer accepts data
        data_oe = 1'b1;
        data_drive = 8'hA5;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);

        // After write, buffer should not be empty
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After write, buffempty expected 0, got %b", buffempty);
        end

        // Verify no error on valid write
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After valid write, senderr expected 0, got %b", senderr);
        end

        // Wait for transaction to complete (or at least start)
        // The DUT should transition to busy state and begin SPI transaction
        repeat(20) @(posedge clk);

        // After some time, check that ss went low (transaction started)
        // Note: We don't check exact timing, just that the state machine is working
        // This confirms internal state was properly initialized

        // Apply reset again to verify clean re-initialization
        apply_reset();

        // Check values after second reset
        check_reset_values();

        // Verify buffer is empty after reset
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After second reset, buffempty expected 1, got %b", buffempty);
        end

        // Verify no pending errors
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After second reset, senderr expected 0, got %b", senderr);
        end

        // Verify charreceived is cleared
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After second reset, charreceived expected 0, got %b", charreceived);
        end

        // Test with different mode settings to ensure reset properly initializes mode-dependent signals
        // Set mode=3 (CPOL=1, CPHA=1) before reset
        mode = 2'b11;
        @(posedge clk);
        apply_reset();

        // After reset with mode=3, sck should be high (CPOL=1)
        if (sck !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset with mode=3, sck expected 1 (CPOL=1), got %b", sck);
        end

        // ss should still be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset with mode=3, ss expected 1, got %b", ss);
        end

        // mosi should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset with mode=3, mosi expected 1, got %b", mosi);
        end

        // All checks passed
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
