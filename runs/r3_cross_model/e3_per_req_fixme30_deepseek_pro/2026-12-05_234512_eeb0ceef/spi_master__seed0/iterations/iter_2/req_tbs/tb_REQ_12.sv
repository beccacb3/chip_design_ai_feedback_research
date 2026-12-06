// Testbench for REQ_12: MOSI output is driven high when slave select is deasserted,
// otherwise it reflects the internal MOSI signal.
module tb_REQ_12;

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

    // Bidirectional data bus control
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // Testbench-local variables
    integer timeout;
    logic mosi_toggled;
    logic mosi_prev;
    logic prev_charreceived;

    // Instantiate DUT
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer and start transmission
    task automatic write_data(input [WORD_LEN-1:0] value);
        timeout = 0;
        // Wait until buffer is empty, with timeout
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > 10000) begin
                $fatal(1, "FAIL: [REQ_12] Timeout waiting for buffempty to assert");
            end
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

    // Task to wait for transmission to complete (charreceived toggles)
    task automatic wait_transaction_done();
        // Capture current charreceived state just before waiting
        prev_charreceived = charreceived;
        timeout = 0;
        // Wait for charreceived to change state (toggle)
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > 100000) begin
                $fatal(1, "FAIL: [REQ_12] Timeout waiting for charreceived to toggle");
            end
        end
    endtask

    // Task to wait for SS to deassert (transaction complete)
    task automatic wait_ss_deassert();
        timeout = 0;
        while (ss !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > 100000) begin
                $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS to deassert");
            end
        end
    endtask

    // Task to verify MOSI toggles while SS is low
    task automatic check_mosi_toggles_during_transaction();
        mosi_toggled = 1'b0;
        mosi_prev = mosi;
        timeout = 0;
        // Monitor while SS is low, with timeout
        while (ss === 1'b0) begin
            @(posedge clk);
            if (mosi !== mosi_prev) begin
                mosi_toggled = 1'b1;
            end
            mosi_prev = mosi;
            timeout = timeout + 1;
            if (timeout > 100000) begin
                $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS to deassert during toggle check");
            end
        end
        if (!mosi_toggled) begin
            $fatal(1, "FAIL: [REQ_12] MOSI did not toggle during transmission (SS asserted). It may be stuck high.");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        mosi_toggled = 1'b0;
        mosi_prev = 1'b0;
        prev_charreceived = 1'b0;
        timeout = 0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: Verify MOSI is high when SS is deasserted (idle)
        // ------------------------------------------------------------
        // After reset, SS should be high (deasserted) and MOSI should be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] After reset, SS is not deasserted (expected 1, got %b)", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] When SS is deasserted, MOSI is not high (expected 1, got %b)", mosi);
        end
        $display("Check 1 passed: MOSI is high when SS is deasserted (idle state).");

        // ------------------------------------------------------------
        // Test 2: Verify MOSI reflects internal MOSI when SS is asserted (during transmission)
        // ------------------------------------------------------------
        // Configure DUT for a known transmission
        // prescaller = 0 (fastest clock), lsbfirst = 0 (MSB first), mode = 0 (CPOL=0, CPHA=0)
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1; // Drive MISO high to see if MOSI differs

        // Write data 0xAA (10101010 binary) to transmit
        // MSB first: bits will be shifted out as 1,0,1,0,1,0,1,0
        write_data(8'hAA);

        // Wait a few cycles for SS to assert and transmission to start
        @(posedge clk);
        @(posedge clk);

        // Now SS should be asserted (low) during transmission
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] SS is not asserted during transmission (expected 0, got %b)", ss);
        end

        // During transmission, MOSI should reflect the internal shift register output
        // It should not be forced high; it should be toggling according to data
        check_mosi_toggles_during_transaction();
        $display("Check 2 passed: MOSI toggles (reflects internal signal) when SS is asserted.");

        // After transaction, SS should be deasserted again
        @(posedge clk);
        @(posedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS is not deasserted after transaction (expected 1, got %b)", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] After transaction, when SS is deasserted, MOSI is not high (expected 1, got %b)", mosi);
        end
        $display("Check 3 passed: MOSI returns to high after transaction when SS is deasserted.");

        // ------------------------------------------------------------
        // Test 3: Verify MOSI behavior with different data pattern
        // ------------------------------------------------------------
        // Write data 0x00 (all zeros) and verify MOSI toggles low during transmission
        write_data(8'h00);

        @(posedge clk);
        @(posedge clk);

        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] SS is not asserted during second transmission (expected 0, got %b)", ss);
        end

        // Verify MOSI toggles during this transmission (even with all-zero data,
        // the internal signal should drive MOSI, not force it high)
        check_mosi_toggles_during_transaction();

        @(posedge clk);
        @(posedge clk);
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] After second transaction, MOSI is not high when SS deasserted (expected 1, got %b)", mosi);
        end
        $display("Check 4 passed: MOSI high after second transaction with all-zero data.");

        // ------------------------------------------------------------
        // Test 4: Verify MOSI during back-to-back transactions
        // ------------------------------------------------------------
        // Write first data
        write_data(8'h55);
        wait_ss_deassert();

        @(posedge clk);
        // Between transactions, SS should be deasserted and MOSI high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS not deasserted between transactions (expected 1, got %b)", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI not high between transactions (expected 1, got %b)", mosi);
        end
        $display("Check 5 passed: MOSI high between back-to-back transactions.");

        // Write second data immediately
        write_data(8'hFF);
        @(posedge clk);
        @(posedge clk);
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] SS not asserted during back-to-back transaction (expected 0, got %b)", ss);
        end
        // Verify MOSI toggles during this transmission
        check_mosi_toggles_during_transaction();
        $display("Check 6 passed: MOSI toggles during back-to-back transmission.");

        @(posedge clk);
        @(posedge clk);
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI not high after back-to-back transaction (expected 1, got %b)", mosi);
        end
        $display("Check 7 passed: MOSI high after back-to-back transaction.");

        // ------------------------------------------------------------
        // All checks passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_12]");
        $finish;
    end

endmodule
