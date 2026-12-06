`timescale 1ns / 1ps

module tb_REQ_03;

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
        res_senderr <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT (single-cycle pulse)
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
    endtask

    // Task to attempt a write and return immediately (for back-to-back writes)
    task automatic attempt_write(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion
    task automatic wait_for_idle();
        repeat (500) @(posedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] DUT did not return to idle state after transaction");
        end
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // ============================================
    // Test: write_when_full
    // Description: A send error is asserted when a write is attempted
    // while the input buffer is not empty.
    // ============================================
    task automatic test_write_when_full();
        $display("Running test: write_when_full");
        apply_reset();

        // Verify initial state: senderr should be 0 after reset
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr not 0 after reset");
        end

        // Verify buffempty is initially 1
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] buffempty not 1 after reset");
        end

        // First write: should succeed, buffer becomes full
        // Use write_data which asserts wr for one cycle and returns
        // immediately after the posedge where wr is deasserted
        write_data(8'hA5);

        // Sample buffempty on the negedge after the write to avoid races
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] buffempty not 0 after first write");
        end

        // senderr should still be 0
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr asserted after valid write");
        end

        // Second write while buffer is full: should assert senderr
        // Drive the write on the very next posedge while buffer is still occupied
        @(posedge clk);
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;

        // Sample senderr on negedge to allow combinational logic to settle
        @(negedge clk);
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr not asserted when writing to full buffer");
        end

        // Wait for the first transaction to complete
        wait_for_idle();

        $display("PASS: write_when_full");
    endtask

    // ============================================
    // Test: clear_error
    // Description: senderr is cleared when res_senderr is asserted.
    // ============================================
    task automatic test_clear_error();
        $display("Running test: clear_error");
        apply_reset();

        // First write: fill buffer
        write_data(8'hA5);

        // Sample buffempty on negedge
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] buffempty not 0 after first write in clear_error test");
        end

        // Second write while full: assert senderr
        @(posedge clk);
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;

        // Sample senderr on negedge
        @(negedge clk);
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr not asserted before clear_error test");
        end

        // Clear senderr using res_senderr
        @(posedge clk);
        clear_senderr();

        // Verify senderr is cleared
        @(negedge clk);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr not cleared after res_senderr assertion");
        end

        // Wait for transaction to complete
        wait_for_idle();

        $display("PASS: clear_error");
    endtask

    // ============================================
    // Test: reset_clear_error
    // Description: senderr is cleared on reset.
    // ============================================
    task automatic test_reset_clear_error();
        $display("Running test: reset_clear_error");
        apply_reset();

        // First write: fill buffer
        write_data(8'hA5);

        // Sample buffempty on negedge
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] buffempty not 0 after first write in reset_clear_error test");
        end

        // Second write while full: assert senderr
        @(posedge clk);
        data_oe <= 1'b1;
        data_drive <= 8'h5A;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;

        // Sample senderr on negedge
        @(negedge clk);
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr not asserted before reset_clear_error test");
        end

        // Apply reset
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);

        // Verify senderr is cleared after reset
        @(negedge clk);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr not cleared after reset");
        end

        // Verify buffempty is 1 after reset
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] buffempty not 1 after reset");
        end

        $display("PASS: reset_clear_error");
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Release reset
        repeat (2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Run all tests
        test_write_when_full();
        test_clear_error();
        test_reset_clear_error();

        $display("PASS: [REQ_03]");
        $finish;
    end

endmodule
