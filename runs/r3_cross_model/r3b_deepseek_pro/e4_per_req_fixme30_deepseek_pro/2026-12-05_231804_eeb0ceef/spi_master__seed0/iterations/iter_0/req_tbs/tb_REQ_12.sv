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

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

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
        data_oe <= 1'b0;
        wr <= 1'b0;
        rd <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        data_oe <= 1'b1;
        data_drv <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion
    task automatic wait_transaction_done();
        // Wait until charreceived toggles (transaction complete)
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Timeout counter
        integer timeout;
        timeout = 0;
        while (charreceived === prev_charreceived && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_12] Timeout waiting for transaction completion");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        data_oe = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // Test 1: Verify MOSI is high when SS is deasserted (idle state)
        $display("Test 1: Check MOSI high when SS deasserted (idle)");
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS should be deasserted (high) in idle state");
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted");
        end

        // Test 2: Start a transaction and verify MOSI behavior during active SS
        $display("Test 2: Check MOSI behavior when SS is asserted (active transaction)");
        // Configure for a known transaction
        prescaller <= 3'd0;  // Fastest clock
        lsbfirst <= 1'b0;    // MSB first
        mode <= 2'b00;       // Mode 0
        miso <= 1'b1;        // Drive MISO high to see clear pattern

        // Write data to initiate transaction
        write_data(8'hA5);  // 10100101 binary

        // Wait a few cycles for transaction to start
        @(posedge clk);
        @(posedge clk);

        // Now SS should be asserted (low) during transaction
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] SS should be asserted (low) during transaction");
        end

        // During transaction, MOSI should reflect internal shift register (not forced high)
        // We can verify that MOSI is not constantly high during SS low
        // Sample MOSI at multiple points during transaction
        integer sample_count;
        logic mosi_toggled;
        mosi_toggled = 1'b0;
        sample_count = 0;

        // Wait for transaction to complete, sampling MOSI
        while (ss === 1'b0 && sample_count < 1000) begin
            @(posedge clk);
            if (mosi === 1'b0) begin
                mosi_toggled = 1'b1;
            end
            sample_count = sample_count + 1;
        end

        if (sample_count >= 1000) begin
            $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS to deassert");
        end

        // Verify that MOSI was not constantly high during SS low
        // (it should have toggled at least once for data 0xA5)
        if (!mosi_toggled) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should reflect internal signal (not forced high) when SS is asserted");
        end

        // Test 3: After transaction completes, verify MOSI returns high
        $display("Test 3: Check MOSI returns high after SS deasserts");
        // Wait for transaction to complete
        wait_transaction_done();

        // After transaction, SS should be deasserted
        @(posedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS should be deasserted after transaction");
        end

        // MOSI should be high when SS is deasserted
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted after transaction");
        end

        // Test 4: Multiple transactions to ensure consistent behavior
        $display("Test 4: Multiple transactions - MOSI behavior consistency");
        repeat (3) begin
            // Write new data
            write_data(8'h5A);  // Different pattern

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI is not forced high during SS low
            mosi_toggled = 1'b0;
            while (ss === 1'b0) begin
                @(posedge clk);
                if (mosi === 1'b0) begin
                    mosi_toggled = 1'b1;
                end
            end

            if (!mosi_toggled) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should reflect internal signal during SS assertion in multiple transactions");
            end

            // After SS deasserts, MOSI should be high
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion in multiple transactions");
            end

            // Wait for transaction to complete
            wait_transaction_done();
        end

        // Test 5: Verify MOSI behavior with different SPI modes
        $display("Test 5: MOSI behavior across different SPI modes");
        for (int m = 0; m < 4; m++) begin
            mode <= m;
            @(posedge clk);

            // Verify idle state MOSI is high
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle for mode %0d", m);
            end

            // Start transaction
            write_data(8'h33);
            @(posedge clk);

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI toggles during transaction
            mosi_toggled = 1'b0;
            while (ss === 1'b0) begin
                @(posedge clk);
                if (mosi === 1'b0) begin
                    mosi_toggled = 1'b1;
                end
            end

            if (!mosi_toggled) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should toggle during transaction for mode %0d", m);
            end

            // Verify MOSI high after SS deasserts
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion for mode %0d", m);
            end

            wait_transaction_done();
        end

        // Test 6: Verify MOSI behavior with LSB first
        $display("Test 6: MOSI behavior with LSB first");
        lsbfirst <= 1'b1;
        @(posedge clk);

        // Idle check
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle with LSB first");
        end

        write_data(8'h0F);
        @(posedge clk);

        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        mosi_toggled = 1'b0;
        while (ss === 1'b0) begin
            @(posedge clk);
            if (mosi === 1'b0) begin
                mosi_toggled = 1'b1;
            end
        end

        if (!mosi_toggled) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should toggle during transaction with LSB first");
        end

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion with LSB first");
        end

        wait_transaction_done();

        // Test 7: Verify MOSI behavior during back-to-back transactions
        $display("Test 7: MOSI behavior during back-to-back transactions");
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        @(posedge clk);

        // First transaction
        write_data(8'hAA);
        @(posedge clk);
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high between transactions");
        end
        wait_transaction_done();

        // Second transaction immediately
        write_data(8'h55);
        @(posedge clk);
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        mosi_toggled = 1'b0;
        while (ss === 1'b0) begin
            @(posedge clk);
            if (mosi === 1'b0) begin
                mosi_toggled = 1'b1;
            end
        end
        if (!mosi_toggled) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should toggle during second back-to-back transaction");
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after second back-to-back transaction");
        end
        wait_transaction_done();

        // Test 8: Verify MOSI during reset
        $display("Test 8: MOSI behavior during reset");
        rst <= 1'b1;
        @(posedge clk);
        // During reset, SS should be deasserted (high) and MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high during reset (SS deasserted)");
        end
        rst <= 1'b0;
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_12]");
        $finish;
    end

endmodule
