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

    // Task to drive data bus
    task drive_data(input logic [WORD_LEN-1:0] val);
        data_drv = val;
        data_oe = 1'b1;
    endtask

    task release_data();
        data_oe = 1'b0;
    endtask

    // Task to perform a write operation
    task do_write(input logic [WORD_LEN-1:0] val);
        @(negedge clk);
        drive_data(val);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
    endtask

    // Task to wait until DUT is idle
    task wait_idle();
        // Wait for ss to go high and state to become idle
        // We can monitor ss and charreceived to know transaction is done
        @(posedge clk);
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        // Extra cycle for safety
        @(posedge clk);
    endtask

    // Task to reset DUT
    task do_reset();
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        do_reset();

        // ------------------------------------------------------------
        // Test 1: Verify MOSI is high when SS is deasserted (high)
        // ------------------------------------------------------------
        $display("Test 1: Check MOSI high when SS is deasserted");
        // After reset, SS should be high (deasserted)
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS expected high after reset, got %b", ss);
        end
        // Check MOSI is high
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high when SS deasserted, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 2: Verify MOSI reflects internal signal when SS is asserted (low)
        // We need to initiate a transaction and observe MOSI during transmission
        // ------------------------------------------------------------
        $display("Test 2: Check MOSI reflects internal MOSI when SS is asserted");

        // Configure for a known transaction
        prescaller = 3'd0;  // Fastest clock
        lsbfirst = 1'b0;    // MSB first
        mode = 2'b00;       // Mode 0
        miso = 1'b1;        // Drive MISO high to see clear pattern

        // Write data 0xA5 (10100101) - MSB first: 1,0,1,0,0,1,0,1
        do_write(8'hA5);

        // Wait for SS to go low (asserted)
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Now SS is low, we should see MOSI toggling according to data
        // We'll sample MOSI at the appropriate edges based on mode 0
        // Mode 0: CPOL=0, CPHA=0 -> data sampled on rising edge of SCK,
        // data changes on falling edge. We'll check MOSI just after SCK falling edge.

        // Wait for first SCK falling edge (after SS assertion)
        // In mode 0, SCK starts low, first edge is rising, then falling
        // We need to wait for the first falling edge to see first bit
        @(negedge sck);  // First falling edge - first bit (MSB=1) should be on MOSI
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (MSB of 0xA5) on first bit, got %b", mosi);
        end

        @(negedge sck);  // Second bit (0)
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on second bit, got %b", mosi);
        end

        @(negedge sck);  // Third bit (1)
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on third bit, got %b", mosi);
        end

        @(negedge sck);  // Fourth bit (0)
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on fourth bit, got %b", mosi);
        end

        @(negedge sck);  // Fifth bit (0)
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on fifth bit, got %b", mosi);
        end

        @(negedge sck);  // Sixth bit (1)
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on sixth bit, got %b", mosi);
        end

        @(negedge sck);  // Seventh bit (0)
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on seventh bit, got %b", mosi);
        end

        @(negedge sck);  // Eighth bit (1) - LSB
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (LSB of 0xA5) on eighth bit, got %b", mosi);
        end

        // Wait for transaction to complete (SS goes high)
        wait_idle();

        // ------------------------------------------------------------
        // Test 3: Verify MOSI returns high after SS deasserts
        // ------------------------------------------------------------
        $display("Test 3: Check MOSI returns high after SS deasserts");
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS expected high after transaction, got %b", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after SS deasserted, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 4: Test with different data pattern (0x00) to see MOSI low during transaction
        // ------------------------------------------------------------
        $display("Test 4: Check MOSI with all-zero data when SS asserted");
        do_write(8'h00);
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Check first bit after SS assertion
        @(negedge sck);
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 for all-zero data, got %b", mosi);
        end

        // Wait for completion
        wait_idle();

        // Verify MOSI high again
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-zero transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 5: Test with LSB first mode
        // ------------------------------------------------------------
        $display("Test 5: Check MOSI with LSB first mode");
        lsbfirst = 1'b1;  // LSB first
        // Write 0xC3 (11000011) - LSB first: 1,1,0,0,0,0,1,1
        do_write(8'hC3);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Check LSB first bit order
        @(negedge sck);  // First bit: LSB=1
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (LSB of 0xC3) on first bit, got %b", mosi);
        end

        @(negedge sck);  // Second bit: 1
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on second bit, got %b", mosi);
        end

        @(negedge sck);  // Third bit: 0
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on third bit, got %b", mosi);
        end

        wait_idle();

        // Verify MOSI high after transaction
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after LSB-first transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 6: Test with SPI Mode 3 (CPOL=1, CPHA=1)
        // ------------------------------------------------------------
        $display("Test 6: Check MOSI behavior with SPI Mode 3");
        mode = 2'b11;  // Mode 3
        lsbfirst = 1'b0;  // MSB first
        // Write 0x5A (01011010)
        do_write(8'h5A);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // In mode 3, SCK starts high, first edge is falling, data changes on rising edge
        // We'll check MOSI after SCK rising edge (when data is stable)
        @(posedge sck);  // First rising edge - first bit (MSB=0)
        if (mosi !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 0 (MSB of 0x5A) in mode 3, got %b", mosi);
        end

        @(posedge sck);  // Second bit (1)
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected 1 in mode 3, got %b", mosi);
        end

        wait_idle();

        // Verify MOSI high after transaction
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after mode 3 transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 7: Verify MOSI during idle state between transactions
        // ------------------------------------------------------------
        $display("Test 7: Check MOSI stays high during idle between transactions");
        // Already idle, check MOSI
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high during idle, got %b", mosi);
        end

        // Do another transaction
        mode = 2'b00;
        do_write(8'hFF);
        wait_idle();

        // Check MOSI after transaction
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after second transaction, got %b", mosi);
        end

        $display("PASS: [REQ_12]");
        $finish;
    end

endmodule
