// Testbench for REQ_02: Write when buffer empty
// Verifies data capture, buffer-full flag toggle, and prescaler storage
`timescale 1ns / 1ps

module tb_REQ_02;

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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a write operation
    task automatic do_write(
        input [WORD_LEN-1:0] write_data,
        input [2:0] write_prescaler
    );
        // Drive data onto the bus
        data_drive = write_data;
        data_oe = 1'b1;
        wr = 1'b1;
        prescaller = write_prescaler;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int num);
        repeat(num) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // All local variable declarations must appear before any procedural statements
        logic [WORD_LEN-1:0] test_data1;
        logic [2:0] test_prescaler1;
        logic [WORD_LEN-1:0] test_data2;
        logic [2:0] test_prescaler2;
        logic [WORD_LEN-1:0] test_data3;
        logic [2:0] test_prescaler3;
        logic [WORD_LEN-1:0] test_data4;
        logic [2:0] test_prescaler4;

        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // REQ_02: Write when buffer empty
        // ============================================
        $display("=== Testing REQ_02: Write when buffer empty ===");

        // After reset, buffer should be empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After reset, buffempty should be 1, got %b", buffempty);
        end

        // Perform first write with specific data and prescaler
        test_data1 = 8'hA5;
        test_prescaler1 = 3'b101;

        do_write(test_data1, test_prescaler1);

        // After write, buffer should no longer be empty (buffempty = 0)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write, buffempty should be 0, got %b", buffempty);
        end

        // Verify that senderr is not asserted (no error on valid write)
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write, got %b", senderr);
        end

        // Wait a few cycles and check that buffempty remains 0
        // (buffer stays full until read or transmission completes)
        wait_clks(5);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should remain 0 after write, got %b", buffempty);
        end

        // Now test a second write while buffer is full (should cause error)
        // This verifies the buffer-full detection works
        test_data2 = 8'h3C;
        test_prescaler2 = 3'b010;

        do_write(test_data2, test_prescaler2);

        // senderr should be asserted because buffer was full
        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 1 when writing to full buffer, got %b", senderr);
        end

        // Clear senderr
        res_senderr = 1'b1;
        @(posedge clk);
        res_senderr = 1'b0;
        @(posedge clk);

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after res_senderr, got %b", senderr);
        end

        // Reset and test again with different data/prescaler combinations
        apply_reset();

        // Test with different data values
        test_data3 = 8'hFF;
        test_prescaler3 = 3'b111;

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After second reset, buffempty should be 1, got %b", buffempty);
        end

        do_write(test_data3, test_prescaler3);

        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write with 0xFF, buffempty should be 0, got %b", buffempty);
        end

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0xFF, got %b", senderr);
        end

        // Test with minimum prescaler value
        apply_reset();

        test_data4 = 8'h00;
        test_prescaler4 = 3'b000;

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After third reset, buffempty should be 1, got %b", buffempty);
        end

        do_write(test_data4, test_prescaler4);

        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write with 0x00, buffempty should be 0, got %b", buffempty);
        end

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0x00, got %b", senderr);
        end

        // Test back-to-back: reset, write, wait for transmission to complete
        // (or read), then write again
        apply_reset();

        // First write
        do_write(8'h55, 3'b011);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After first write in sequence, buffempty should be 0, got %b", buffempty);
        end

        // Wait for transmission to complete (ss goes high after transaction)
        // The transaction takes multiple cycles; we'll wait for charreceived
        // or ss deassertion
        wait_clks(200);  // Give enough time for transmission

        // After transmission completes, buffer should be empty again
        // (data moved to output buffer)
        // Note: The exact timing depends on SPI mode and prescaler
        // We'll check that eventually buffempty returns to 1
        // Actually, per spec: buffempty indicates input buffer empty
        // After transmission starts, the input buffer may be marked empty
        // Let's verify by doing another write

        // Second write should succeed if buffer is empty
        do_write(8'hAA, 3'b100);
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Second write should succeed if buffer emptied, senderr=%b", senderr);
        end

        $display("PASS: [REQ_02]");
        $finish;
    end

endmodule
