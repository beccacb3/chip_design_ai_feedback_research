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
    task automatic apply_reset;
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to check reset values for a given mode
    task automatic check_reset_values(input [1:0] exp_mode);
        logic exp_sck;
        // Declare all local variables before any procedural statements
        exp_sck = exp_mode[1];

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

        // Check sck idle level based on mode (CPOL)
        // mode[1] is CPOL: 0 -> sck low, 1 -> sck high
        if (sck !== exp_sck) begin
            $fatal(1, "FAIL: [REQ_01] After reset with mode=%b, sck expected %b (CPOL=%b), got %b",
                   exp_mode, exp_sck, exp_mode[1], sck);
        end

        // Check mosi is high (idle state with ss deasserted)
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset, mosi expected 1, got %b", mosi);
        end
    endtask

    // Task to initialize inputs to known values
    task automatic init_inputs;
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

    // Task to perform a write to the DUT buffer
    // Drives data and wr before the posedge to avoid race conditions
    task automatic do_write(input [WORD_LEN-1:0] write_data);
        // Drive data and wr on negedge to ensure setup time before posedge
        @(negedge clk);
        data_oe = 1'b1;
        data_drive = write_data;
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        // Wait for posedge so DUT samples the write
        @(posedg clk);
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
        repeat(2) @(posedg clk);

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
        @(posedg clk);

        // ============================================
        // Scenario 2: reset_released
        // Verify that after reset release, all internal state is properly initialized
        // ============================================
        $display("Starting reset_released scenario");

        // Check values immediately after reset release (mode=0)
        check_reset_values(2'b00);

        // Verify that buffer is empty and we can write to it
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After reset release, buffer should be empty");
        end

        // Attempt a write using race-free task
        do_write(8'hA5);

        // After write, buffer should not be empty
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After write, buffempty expected 0, got %b", buffempty);
        end

        // Verify no error on valid write
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After valid write, senderr expected 0, got %b", senderr);
        end

        // Wait for transaction to complete
        repeat(100) @(posedg clk);

        // After transaction completes, buffer should be empty again
        // and charreceived should have been asserted at some point
        // (We check that the state machine ran by verifying ss returned high)
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After transaction, ss expected 1, got %b", ss);
        end

        // Apply reset again to verify clean re-initialization
        apply_reset();

        // Check values after second reset (mode still 0)
        check_reset_values(2'b00);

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

        // ============================================
        // Test with different mode settings to ensure reset properly
        // initializes mode-dependent signals
        // ============================================

        // Test mode=1 (CPOL=0, CPHA=1)
        mode = 2'b01;
        @(posedge clk);
        apply_reset();
        check_reset_values(2'b01);

        // Test mode=2 (CPOL=1, CPHA=0)
        mode = 2'b10;
        @(posedge clk);
        apply_reset();
        check_reset_values(2'b10);

        // Test mode=3 (CPOL=1, CPHA=1)
        mode = 2'b11;
        @(posedg clk);
        apply_reset();
        check_reset_values(2'b11);

        // ============================================
        // Verify write after reset with mode=3 works correctly
        // ============================================
        do_write(8'h5A);

        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After write with mode=3, buffempty expected 0, got %b", buffempty);
        end

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After valid write with mode=3, senderr expected 0, got %b", senderr);
        end

        // Wait for transaction to complete
        repeat(100) @(posedg clk);

        // Verify ss returned high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After transaction with mode=3, ss expected 1, got %b", ss);
        end

        // ============================================
        // Verify that res_senderr clears senderr after an error
        // ============================================
        apply_reset();
        check_reset_values(2'b00);

        // Attempt to write when buffer is not empty (write twice without waiting)
        do_write(8'hAA);
        // Buffer should now be full
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After first write, buffempty expected 0, got %b", buffempty);
        end

        // Attempt second write while buffer is full - should cause senderr
        do_write(8'hBB);

        // Check that senderr is asserted
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_01] After write to full buffer, senderr expected 1, got %b", senderr);
        end

        // Now use res_senderr to clear the error
        @(negedge clk);
        res_senderr = 1'b1;
        @(negedge clk);
        res_senderr = 1'b0;
        @(posedg clk);

        // Check that senderr is cleared
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After res_senderr, senderr expected 0, got %b", senderr);
        end

        // Verify reset also clears senderr
        apply_reset();
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_01] After reset following error, senderr expected 0, got %b", senderr);
        end

        // All checks passed
        $display("PASS: [REQ_01]");
        $finish;
    end

endmodule
