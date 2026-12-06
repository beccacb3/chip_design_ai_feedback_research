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
    task automatic apply_reset;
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

    // Task to wait for transaction completion by monitoring SS deassertion
    // Returns when SS transitions from low to high (transaction done)
    task automatic wait_ss_deassert;
        integer timeout;
        timeout = 0;
        // Wait for SS to go low first (transaction start)
        while (ss !== 1'b0 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS assertion");
        end
        // Now wait for SS to go high (transaction end)
        timeout = 0;
        while (ss !== 1'b1 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS deassertion");
        end
    endtask

    // Task to verify MOSI toggles during SS assertion
    // Samples MOSI while SS is low and checks it's not constantly high
    task automatic check_mosi_toggles_during_transaction;
        integer sample_count;
        logic mosi_toggled;
        mosi_toggled = 1'b0;
        sample_count = 0;
        while (ss === 1'b0 && sample_count < 10000) begin
            @(posedge clk);
            if (mosi === 1'b0) begin
                mosi_toggled = 1'b1;
            end
            sample_count = sample_count + 1;
        end
        if (sample_count >= 10000) begin
            $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS deassertion during MOSI sampling");
        end
        if (!mosi_toggled) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should reflect internal signal (not forced high) when SS is asserted");
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        integer m;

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

        // Wait for SS to assert
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Now SS should be asserted (low) during transaction
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] SS should be asserted (low) during transaction");
        end

        // During transaction, MOSI should reflect internal shift register (not forced high)
        // Sample MOSI until SS deasserts
        check_mosi_toggles_during_transaction();

        // After SS deasserts, MOSI should be high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted after transaction");
        end

        // Test 3: Multiple transactions to ensure consistent behavior
        $display("Test 3: Multiple transactions - MOSI behavior consistency");
        repeat (3) begin
            // Write new data
            write_data(8'h5A);  // Different pattern

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI toggles during SS low
            check_mosi_toggles_during_transaction();

            // After SS deasserts, MOSI should be high
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion in multiple transactions");
            end
        end

        // Test 4: Verify MOSI behavior with different SPI modes
        $display("Test 4: MOSI behavior across different SPI modes");
        for (m = 0; m < 4; m++) begin
            mode <= m;
            @(posedge clk);

            // Verify idle state MOSI is high
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle for mode %0d", m);
            end

            // Start transaction
            write_data(8'h33);

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI toggles during transaction
            check_mosi_toggles_during_transaction();

            // Verify MOSI high after SS deasserts
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion for mode %0d", m);
            end
        end

        // Test 5: Verify MOSI behavior with LSB first
        $display("Test 5: MOSI behavior with LSB first");
        lsbfirst <= 1'b1;
        mode <= 2'b00;
        @(posedge clk);

        // Idle check
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle with LSB first");
        end

        write_data(8'h0F);

        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        check_mosi_toggles_during_transaction();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion with LSB first");
        end

        // Test 6: Verify MOSI behavior during back-to-back transactions
        $display("Test 6: MOSI behavior during back-to-back transactions");
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        @(posedge clk);

        // First transaction
        write_data(8'hAA);
        wait_ss_deassert();
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high between transactions");
        end

        // Second transaction immediately
        write_data(8'h55);
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        check_mosi_toggles_during_transaction();
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after second back-to-back transaction");
        end

        // Test 7: Verify MOSI during reset
        $display("Test 7: MOSI behavior during reset");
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
