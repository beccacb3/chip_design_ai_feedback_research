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

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Internal DUT signal probing via hierarchical paths
    // (Icarus Verilog supports hierarchical references)
    wire        dut_Ld;
    wire        dut_CE_BitCnt;
    wire [2:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;

    assign dut_Ld        = dut.Ld;
    assign dut_CE_BitCnt = dut.CE_BitCnt;
    assign dut_BitCnt    = dut.BitCnt;
    assign dut_TC_BitCnt = dut.TC_BitCnt;

    // Task: apply reset
    task automatic apply_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        MISO <= 1'b0;
        repeat(4) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: configure SPI parameters
    task automatic configure(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task: start a transfer by asserting DAV with given TD
    task automatic start_transfer(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: wait for a specific number of CE_BitCnt pulses
    // Returns when the specified number of CE_BitCnt rising edges have been observed
    task automatic wait_ce_bitcnt(input int count);
        int seen;
        seen = 0;
        while (seen < count) begin
            @(posedge Clk);
            if (dut_CE_BitCnt === 1'b1)
                seen = seen + 1;
        end
    endtask

    // Task: wait until SS goes high (end of transfer)
    task automatic wait_ss_high();
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify that BitCnt resets to 7 when Ld is asserted (new
    // transfer starts) and when terminal count is reached.
    // =========================================================================
    task automatic test_bit_counter_reset();
        integer i;
        reg [2:0] prev_bitcnt;

        $display("Running test_bit_counter_reset...");

        // --- Sub-test 1: Reset on Ld (start of transfer) ---
        apply_reset();
        configure(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h0AA);

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        if (dut_BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After Ld, BitCnt expected 7, got %0d", dut_BitCnt);
        end

        // Wait for transfer to complete
        wait_ss_high();

        // Start another transfer and verify reset to 7 again
        start_transfer(9'h055);
        @(posedge Clk);
        if (dut_BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After second Ld, BitCnt expected 7, got %0d", dut_BitCnt);
        end
        wait_ss_high();

        // --- Sub-test 2: Reset on terminal count ---
        // We need to observe that after the last bit (BitCnt=0), on the next
        // CE_BitCnt, BitCnt wraps back to 7 (or is reset to 7).
        // We'll monitor during a transfer.
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);
        start_transfer(9'h0AA);

        // Wait until BitCnt becomes 0
        while (dut_BitCnt !== 3'd0) begin
            @(posedge Clk);
        end

        // Now BitCnt is 0. The next CE_BitCnt should cause it to become 7.
        // Wait for the next CE_BitCnt pulse
        wait_ce_bitcnt(1);

        // After that CE_BitCnt, BitCnt should be 7 (reset due to TC)
        if (dut_BitCnt !== 3'd7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After terminal count, BitCnt expected 7, got %0d", dut_BitCnt);
        end

        wait_ss_high();

        $display("  test_bit_counter_reset PASSED");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify that BitCnt decrements by 1 on each CE_BitCnt event
    // during an active transfer.
    // =========================================================================
    task automatic test_bit_counter_decrement();
        integer i;
        reg [2:0] expected;

        $display("Running test_bit_counter_decrement...");

        apply_reset();
        configure(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h0AA);

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        expected = 3'd7;
        if (dut_BitCnt !== expected) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected %0d, got %0d", expected, dut_BitCnt);
        end

        // Now monitor each CE_BitCnt and check decrement
        for (i = 0; i < 8; i++) begin
            // Wait for a CE_BitCnt pulse
            wait_ce_bitcnt(1);
            expected = expected - 1'b1;
            if (dut_BitCnt !== expected) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] After CE_BitCnt, BitCnt expected %0d, got %0d", expected, dut_BitCnt);
            end
        end

        wait_ss_high();

        // Also test with LSB-first configuration
        apply_reset();
        configure(1'b1, 2'b00, 3'b000); // LSB-first, Mode 0, fastest rate

        start_transfer(9'h0AA);
        @(posedge Clk);
        expected = 3'd7;
        if (dut_BitCnt !== expected) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: Initial BitCnt expected %0d, got %0d", expected, dut_BitCnt);
        end

        for (i = 0; i < 8; i++) begin
            wait_ce_bitcnt(1);
            expected = expected - 1'b1;
            if (dut_BitCnt !== expected) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After CE_BitCnt, BitCnt expected %0d, got %0d", expected, dut_BitCnt);
            end
        end

        wait_ss_high();

        $display("  test_bit_counter_decrement PASSED");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify that TC_BitCnt is asserted exactly when BitCnt
    // reaches zero.
    // =========================================================================
    task automatic test_terminal_count_reached();
        integer i;

        $display("Running test_terminal_count_reached...");

        apply_reset();
        configure(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h0AA);
        @(posedge Clk);

        // Monitor BitCnt and TC_BitCnt relationship
        for (i = 7; i >= 0; i--) begin
            // Check that TC_BitCnt is 0 when BitCnt > 0
            if (dut_BitCnt > 0 && dut_TC_BitCnt !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt asserted when BitCnt=%0d (not zero)", dut_BitCnt);
            end

            // Wait for CE_BitCnt
            wait_ce_bitcnt(1);

            // After decrement, if BitCnt is now 0, TC_BitCnt should be 1
            if (dut_BitCnt == 3'd0) begin
                if (dut_TC_BitCnt !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt not asserted when BitCnt=0");
                end
            end
        end

        // After terminal count, on next CE_BitCnt, BitCnt resets to 7 and TC_BitCnt should deassert
        wait_ce_bitcnt(1);
        if (dut_TC_BitCnt !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt still asserted after BitCnt reset to 7");
        end

        wait_ss_high();

        // Test with LSB-first
        apply_reset();
        configure(1'b1, 2'b00, 3'b000);
        start_transfer(9'h0AA);
        @(posedge Clk);

        for (i = 7; i >= 0; i--) begin
            if (dut_BitCnt > 0 && dut_TC_BitCnt !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt asserted when BitCnt=%0d (not zero)", dut_BitCnt);
            end
            wait_ce_bitcnt(1);
            if (dut_BitCnt == 3'd0) begin
                if (dut_TC_BitCnt !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt not asserted when BitCnt=0");
                end
            end
        end

        wait_ce_bitcnt(1);
        if (dut_TC_BitCnt !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt still asserted after BitCnt reset to 7");
        end

        wait_ss_high();

        $display("  test_terminal_count_reached PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Wait a few cycles then release reset globally
        repeat(5) @(posedge Clk);
        Rst = 1'b0;
        repeat(2) @(posedge Clk);

        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();

        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

endmodule
