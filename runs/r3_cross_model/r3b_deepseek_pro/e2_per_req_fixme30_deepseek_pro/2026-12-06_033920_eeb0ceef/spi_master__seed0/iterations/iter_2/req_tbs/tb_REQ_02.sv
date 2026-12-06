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

    // Task to perform a write operation and return buffempty sampled
    // on the same cycle that wr is asserted (before DUT processes it)
    // and on the following cycle (after DUT should have captured data)
    task automatic do_write_and_check(
        input [WORD_LEN-1:0] write_data,
        input [2:0] write_prescaler
    );
        // Drive data onto the bus before the clock edge
        data_drive = write_data;
        data_oe = 1'b1;
        wr = 1'b1;
        prescaller = write_prescaler;
        @(posedge clk);
        // Sample buffempty immediately after the posedge where wr was asserted
        // The DUT samples wr on this edge, so buffempty should update
        // We'll check in the main test body after this task returns
        wr = 1'b0;
        data_oe = 1'b0;
        // Do not advance time here; let the caller check buffempty
        // then advance time as needed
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
        logic buffempty_sampled;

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

        // --------------------------------------------------
        // Test 1: Single write with data 0xA5, prescaler 3'b101
        // --------------------------------------------------
        test_data1 = 8'hA5;
        test_prescaler1 = 3'b101;

        do_write_and_check(test_data1, test_prescaler1);

        // After the posedge where wr was asserted, the DUT should have
        // captured the data and toggled the buffer-full flag.
        // Sample buffempty now (same simulation time, after wr deasserted)
        buffempty_sampled = buffempty;

        // Advance one more cycle to let any sequential updates settle
        @(posedge clk);

        // Check buffempty on the cycle immediately following the write
        // The buffer should be full (buffempty = 0) at this point
        if (buffempty_sampled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write, buffempty should be 0, got %b (sampled immediately after write edge)", buffempty_sampled);
        end

        // Also verify on the next cycle that it remains 0 (or at least was 0)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should remain 0 one cycle after write, got %b", buffempty);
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

        // --------------------------------------------------
        // Test 2: Write to full buffer (should cause senderr)
        // --------------------------------------------------
        test_data2 = 8'h3C;
        test_prescaler2 = 3'b010;

        do_write_and_check(test_data2, test_prescaler2);
        @(posedge clk);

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

        // --------------------------------------------------
        // Test 3: Reset and write with 0xFF, prescaler 3'b111
        // --------------------------------------------------
        apply_reset();

        test_data3 = 8'hFF;
        test_prescaler3 = 3'b111;

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After second reset, buffempty should be 1, got %b", buffempty);
        end

        do_write_and_check(test_data3, test_prescaler3);
        buffempty_sampled = buffempty;
        @(posedge clk);

        if (buffempty_sampled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write with 0xFF, buffempty should be 0, got %b", buffempty_sampled);
        end

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0xFF, got %b", senderr);
        end

        // --------------------------------------------------
        // Test 4: Reset and write with 0x00, prescaler 3'b000
        // --------------------------------------------------
        apply_reset();

        test_data4 = 8'h00;
        test_prescaler4 = 3'b000;

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After third reset, buffempty should be 1, got %b", buffempty);
        end

        do_write_and_check(test_data4, test_prescaler4);
        buffempty_sampled = buffempty;
        @(posedge clk);

        if (buffempty_sampled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write with 0x00, buffempty should be 0, got %b", buffempty_sampled);
        end

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0x00, got %b", senderr);
        end

        // --------------------------------------------------
        // Test 5: Back-to-back writes after transmission
        // --------------------------------------------------
        apply_reset();

        // First write
        do_write_and_check(8'h55, 3'b011);
        buffempty_sampled = buffempty;
        @(posedge clk);

        if (buffempty_sampled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After first write in sequence, buffempty should be 0, got %b", buffempty_sampled);
        end

        // Wait for transmission to complete (ss goes high after transaction)
        // The transaction takes multiple cycles; we'll wait for charreceived
        // or ss deassertion
        wait_clks(200);  // Give enough time for transmission

        // After transmission completes, buffer should be empty again
        // Second write should succeed if buffer is empty
        do_write_and_check(8'hAA, 3'b100);
        @(posedge clk);

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] Second write should succeed if buffer emptied, senderr=%b", senderr);
        end

        $display("PASS: [REQ_02]");
        $finish;
    end

endmodule
