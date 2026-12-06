// Testbench for REQ_BIT_COUNTING
// Verifies BitCnt reset, decrement, and terminal count behavior
module tb_REQ_BIT_COUNTING;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Internal signal probing via hierarchical paths
    // These are used to observe internal state for verification
    wire [2:0] BitCnt;
    wire       TC_BitCnt;
    wire       Ld;
    wire       CE_BitCnt;

    // Hierarchical access to internal signals
    // Note: Icarus Verilog supports hierarchical references
    assign BitCnt    = dut.BitCnt;
    assign TC_BitCnt = dut.TC_BitCnt;
    assign Ld        = dut.Ld;
    assign CE_BitCnt = dut.CE_BitCnt;

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI parameters
    task automatic configure(input bit lsb_val, input bit [1:0] mode_val, input bit [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    task automatic start_transfer(input bit [8:0] tx_data);
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for a specific number of CE_BitCnt events
    // Returns when the specified number of CE_BitCnt pulses have been observed
    task automatic wait_ce_bitcnt(input int count);
        int seen;
        seen = 0;
        while (seen < count) begin
            @(posedge Clk);
            if (CE_BitCnt === 1'b1)
                seen = seen + 1;
        end
    endtask

    // Task: Wait until Ld is asserted
    task automatic wait_ld();
        while (Ld !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // Task: Wait until TC_BitCnt is asserted
    task automatic wait_tc();
        while (TC_BitCnt !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // Task: Wait for a number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify BitCnt resets to 7 when Ld is asserted (new transfer)
    //              and when terminal count is reached.
    // =========================================================================
    task automatic test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Configure: MSB-first, Mode 0, Rate 0 (fastest)
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);  // TD[8]=1, data=0x00

        // Wait for Ld to be asserted
        wait_ld();

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After Ld, BitCnt expected 7, got %0d", BitCnt);
        end

        // Now wait for the transfer to complete (TC_BitCnt asserted)
        wait_tc();

        // At TC_BitCnt, BitCnt should be 0
        if (BitCnt !== 3'd0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] At TC_BitCnt, BitCnt expected 0, got %0d", BitCnt);
        end

        // After TC_BitCnt, on the next CE_BitCnt, BitCnt should reset to 7
        // Wait for the next CE_BitCnt after TC
        wait_ce_bitcnt(1);

        // Now BitCnt should be 7 again (reset after terminal count)
        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC and next CE, BitCnt expected 7, got %0d", BitCnt);
        end

        // Verify that starting another transfer also resets to 7
        // Wait for SS to go high (transfer complete)
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end

        // Start a new transfer
        start_transfer(9'h055);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After second Ld, BitCnt expected 7, got %0d", BitCnt);
        end

        $display("PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify BitCnt decrements on each CE_BitCnt event.
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int prev_cnt;
        int i;

        $display("--- Test: bit_counter_decrement ---");

        // Configure: MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt);
        end

        // Track decrements through all 8 bits
        prev_cnt = 7;
        for (i = 0; i < 8; i++) begin
            // Wait for one CE_BitCnt event
            wait_ce_bitcnt(1);
            @(posedge Clk);

            // BitCnt should have decremented by 1
            if (BitCnt !== ((prev_cnt - 1) & 3'd7)) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] After CE_BitCnt %0d, BitCnt expected %0d, got %0d",
                       i, (prev_cnt - 1) & 3'd7, BitCnt);
            end
            prev_cnt = BitCnt;
        end

        // After 8 decrements, should be at 0 and TC asserted
        if (BitCnt !== 3'd0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 CE_BitCnt events, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 CE_BitCnt events, TC_BitCnt expected 1, got %0d", TC_BitCnt);
        end

        $display("PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify TC_BitCnt is asserted exactly when BitCnt reaches 0.
    // =========================================================================
    task automatic test_terminal_count_reached();
        int i;

        $display("--- Test: terminal_count_reached ---");

        // Configure: MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt);
        end

        // TC should NOT be asserted when BitCnt != 0
        if (TC_BitCnt !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt);
        end

        // Step through each bit, verifying TC is only asserted at 0
        for (i = 0; i < 7; i++) begin
            wait_ce_bitcnt(1);
            @(posedge Clk);

            // TC should be 0 for all non-zero BitCnt values
            if (TC_BitCnt !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt);
            end
        end

        // After 7 decrements, BitCnt should be 0 and TC should be 1
        wait_ce_bitcnt(1);
        @(posedge Clk);

        if (BitCnt !== 3'd0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After final decrement, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt);
        end

        // After TC, on next CE_BitCnt, BitCnt resets to 7 and TC deasserts
        wait_ce_bitcnt(1);
        @(posedge Clk);

        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC reset, BitCnt expected 7, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC reset, TC_BitCnt should be 0, got %0d", TC_BitCnt);
        end

        // Test with LSB-first configuration
        // Wait for current transfer to complete
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end

        configure(1'b1, 2'b00, 3'b000);  // LSB-first
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After Ld, BitCnt expected 7, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt);
        end

        // Step through all bits
        for (i = 0; i < 7; i++) begin
            wait_ce_bitcnt(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt);
            end
        end

        wait_ce_bitcnt(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After final decrement, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt);
        end

        $display("PASS: terminal_count_reached");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize all inputs
        Rst  = 1'b0;
        Clk  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();

        // All tests passed
        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

endmodule
