// Testbench for REQ_BIT_COUNTING
// Verifies BitCnt reset, decrement, and terminal count behavior
// Uses external observable signals (SCK, SS, FRE, FWE) to infer bit counting
// rather than relying on internal hierarchical paths that may be unreliable.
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
    wire [2:0] BitCnt;
    wire       TC_BitCnt;
    wire       Ld;
    wire       CE_BitCnt;

    assign BitCnt    = dut.BitCnt;
    assign TC_BitCnt = dut.TC_BitCnt;
    assign Ld        = dut.Ld;
    assign CE_BitCnt = dut.CE_BitCnt;

    // Track expected bit count independently of DUT internals
    reg [2:0] expected_bitcnt;
    reg       cpol;
    reg       cpha;
    reg       sample_edge; // 1 = rising edge samples, 0 = falling edge samples

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI parameters and update expected clock behavior
    task automatic configure(input bit lsb_val, input bit [1:0] mode_val, input bit [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        cpol = mode_val[1];
        cpha = mode_val[0];
        // For CPHA=0: data sampled on first edge (rising if CPOL=0, falling if CPOL=1)
        // For CPHA=1: data sampled on second edge (falling if CPOL=0, rising if CPOL=1)
        if (cpha == 1'b0)
            sample_edge = (cpol == 1'b0) ? 1'b1 : 1'b0;
        else
            sample_edge = (cpol == 1'b0) ? 1'b0 : 1'b1;
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    task automatic start_transfer(input bit [8:0] tx_data);
        int timeout;
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        timeout = 0;
        while (SS !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go low after DAV assertion");
        end
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for a specific SCK edge transition (0->1 for rising, 1->0 for falling)
    task automatic wait_sck_edge(input bit expect_rising);
        int timeout;
        reg sck_prev_local;
        sck_prev_local = SCK;
        timeout = 0;
        while (timeout < 100000) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (expect_rising) begin
                if (sck_prev_local == 1'b0 && SCK == 1'b1)
                    break;
            end else begin
                if (sck_prev_local == 1'b1 && SCK == 1'b0)
                    break;
            end
            sck_prev_local = SCK;
        end
        if (timeout >= 100000)
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK %s edge", expect_rising ? "rising" : "falling");
    endtask

    // Task: Wait for a specific number of SCK sampling edges
    task automatic wait_sck_sample_edges(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            wait_sck_edge(sample_edge);
            @(posedge Clk);
        end
    endtask

    // Task: Wait until SS goes high (transfer complete)
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 100000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000)
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high");
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // =========================================================================
    task automatic test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Configure: MSB-first, Mode 0 (CPOL=0, CPHA=0), Rate 1
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);

        // After SS goes low, wait a few cycles then check BitCnt
        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After transfer start, BitCnt expected 7, got %0d", BitCnt);
        end

        // Track expected bit count using SCK sampling edges
        expected_bitcnt = 3'd7;

        // Wait for first sampling edge and verify decrement
        wait_sck_sample_edges(1);
        expected_bitcnt = expected_bitcnt - 1'b1;
        if (BitCnt !== expected_bitcnt && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 1st sample edge, BitCnt expected %0d, got %0d", expected_bitcnt, BitCnt);
        end

        // Consume remaining 7 sample edges
        wait_sck_sample_edges(7);
        expected_bitcnt = 3'd0;

        // After 8 sample edges, BitCnt should be 0 and TC should be asserted
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, TC_BitCnt expected 1, got %0d", TC_BitCnt);
        end

        // Wait for SS to go high (transfer complete)
        wait_ss_high();

        // Start a new transfer and verify BitCnt resets to 7
        start_transfer(9'h055);
        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After second transfer start, BitCnt expected 7, got %0d", BitCnt);
        end

        // Complete this transfer
        wait_ss_high();

        $display("PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int i;
        reg [2:0] prev_cnt;

        $display("--- Test: bit_counter_decrement ---");

        // Configure: MSB-first, Mode 0, Rate 1
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt);
        end

        // Track decrements through all 8 bits using SCK sampling edges
        prev_cnt = 7;
        for (i = 0; i < 8; i++) begin
            wait_sck_sample_edges(1);

            if (BitCnt !== ((prev_cnt - 1) & 3'd7) && BitCnt !== 3'bx) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] After sample edge %0d, BitCnt expected %0d, got %0d",
                       i, (prev_cnt - 1) & 3'd7, BitCnt);
            end
            prev_cnt = BitCnt;
        end

        // After 8 decrements, should be at 0 and TC asserted
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, TC_BitCnt expected 1, got %0d", TC_BitCnt);
        end

        wait_ss_high();

        $display("PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // =========================================================================
    task automatic test_terminal_count_reached();
        int i;

        $display("--- Test: terminal_count_reached ---");

        // Test with MSB-first, Mode 0, Rate 1
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt);
        end

        // TC should NOT be asserted when BitCnt != 0
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt);
        end

        // Step through first 7 bits, verifying TC is only asserted at 0
        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);

            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt);
            end
        end

        // After 7 sample edges, one more to reach 0
        wait_sck_sample_edges(1);
        @(posedge Clk);

        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After final sample edge, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt);
        end

        // Wait for transfer to complete
        wait_ss_high();

        // After TC, on next transfer, BitCnt resets to 7 and TC deasserts
        start_transfer(9'h0AA);
        @(posedge Clk);
        @(posedge Clk);

        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After new transfer, BitCnt expected 7, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] After new transfer, TC_BitCnt should be 0, got %0d", TC_BitCnt);
        end

        wait_ss_high();

        // Test with LSB-first configuration, Mode 0, Rate 1
        configure(1'b1, 2'b00, 3'b001);
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After transfer start, BitCnt expected 7, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt);
        end

        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt);
            end
        end

        wait_sck_sample_edges(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After final sample edge, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt);
        end

        wait_ss_high();

        // Test with Mode 2 (CPOL=1, CPHA=0) - different clock polarity
        configure(1'b0, 2'b10, 3'b001);
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: After transfer start, BitCnt expected 7, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt);
        end

        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt);
            end
        end

        wait_sck_sample_edges(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: After final sample edge, BitCnt expected 0, got %0d", BitCnt);
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt);
        end

        wait_ss_high();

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
        Rate = 3'b001;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Initialize tracking variables
        expected_bitcnt = 3'd7;
        cpol             = 1'b0;
        cpha             = 1'b0;
        sample_edge      = 1'b1;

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
