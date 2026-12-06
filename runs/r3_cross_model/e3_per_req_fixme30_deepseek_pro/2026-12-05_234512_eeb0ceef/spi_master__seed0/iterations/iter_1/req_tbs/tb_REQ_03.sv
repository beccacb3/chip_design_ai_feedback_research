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

    // Task to write data to DUT and capture buffempty during the write cycle
    task automatic write_data(input logic [WORD_LEN-1:0] value, output logic buffempty_during_write);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        // Sample buffempty on the cycle wr is asserted (before DUT processes it)
        buffempty_during_write = buffempty;
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data without capturing buffempty
    task automatic write_data_simple(input logic [WORD_LEN-1:0] value);
        logic dummy;
        write_data(value, dummy);
    endtask

    // Task to wait for transmission completion
    task automatic wait_for_idle();
        // Wait until ss goes high and state returns to idle
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        // Extra cycle for state machine to settle
        @(posedge clk);
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // Initial block for test execution
    initial begin
        // Local variables
        logic buffempty_captured;

        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: write_when_full
        // Description: A send error is asserted when a write is attempted
        // while the input buffer is not empty.
        // ============================================
        $display("Test 1: write_when_full");

        // Verify initial state: buffempty should be high, senderr low
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] After reset, buffempty should be 1, got %b", buffempty);
        end
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] After reset, senderr should be 0, got %b", senderr);
        end

        // Write first data byte - capture buffempty during the write cycle
        write_data(8'hA5, buffempty_captured);

        // After write, buffempty should have been low during the write cycle
        // (indicating buffer accepted data before transmission started)
        if (buffempty_captured !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] During first write, buffempty should be 0, got %b", buffempty_captured);
        end

        // Now the buffer is full (or transmission has started).
        // Attempt second write while buffer is not empty - should trigger senderr
        write_data(8'h5A, buffempty_captured);

        // Check senderr is asserted after the second write attempt
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] Write when full should assert senderr, got %b", senderr);
        end

        $display("Test 1 PASSED: senderr asserted on write when full");

        // ============================================
        // Test 2: clear_error
        // Description: senderr is cleared when res_senderr is asserted.
        // ============================================
        $display("Test 2: clear_error");

        // Verify senderr is still asserted from previous test
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr should still be 1 before clear, got %b", senderr);
        end

        // Assert res_senderr to clear the error
        clear_senderr();

        // Check senderr is deasserted
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 0 after res_senderr, got %b", senderr);
        end

        $display("Test 2 PASSED: senderr cleared by res_senderr");

        // ============================================
        // Test 3: reset_clear_error
        // Description: senderr is cleared on reset.
        // ============================================
        $display("Test 3: reset_clear_error");

        // First, trigger senderr again
        // Wait for current transmission to complete
        wait_for_idle();

        // Write first data
        write_data_simple(8'h3C);

        // Attempt second write while buffer is full
        write_data_simple(8'hC3);

        // Verify senderr is asserted
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 1 before reset test, got %b", senderr);
        end

        // Apply reset
        apply_reset();

        // Check senderr is cleared after reset
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 0 after reset, got %b", senderr);
        end

        $display("Test 3 PASSED: senderr cleared by reset");

        // ============================================
        // Test 4: Verify senderr stays low after normal write
        // ============================================
        $display("Test 4: senderr stays low after normal write");

        // After reset, write a single byte
        write_data_simple(8'hFF);

        // Check senderr is not asserted
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 0 after normal write, got %b", senderr);
        end

        $display("Test 4 PASSED: senderr not asserted on normal write");

        // ============================================
        // Test 5: Multiple write attempts while full
        // ============================================
        $display("Test 5: Multiple write attempts while full");

        // Attempt another write while buffer is still full
        write_data_simple(8'h11);

        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 1 on second write while full, got %b", senderr);
        end

        // Attempt yet another write - senderr should stay asserted
        write_data_simple(8'h22);

        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_03] senderr should remain 1 on third write while full, got %b", senderr);
        end

        $display("Test 5 PASSED: senderr remains asserted on repeated writes while full");

        // ============================================
        // Test 6: senderr cleared by res_senderr during busy transmission
        // ============================================
        $display("Test 6: clear senderr during busy transmission");

        // Clear senderr while transmission is ongoing
        clear_senderr();

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_03] senderr should be 0 after res_senderr during busy, got %b", senderr);
        end

        $display("Test 6 PASSED: senderr cleared by res_senderr during busy");

        // All tests passed
        $display("PASS: [REQ_03]");
        $finish;
    end

endmodule
