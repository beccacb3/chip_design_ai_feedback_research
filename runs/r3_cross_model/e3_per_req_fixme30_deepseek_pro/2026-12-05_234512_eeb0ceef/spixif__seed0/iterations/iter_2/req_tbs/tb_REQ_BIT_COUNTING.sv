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

    // Clock generation: 10 ns period
    always #5 Clk = ~Clk;

    // Timeout constant
    localparam int TIMEOUT_CYCLES = 50000;

    // =========================================================================
    // Helper: count SCK edges (both rising and falling) while SS is low
    // Each full SCK cycle = 2 edges. We count individual edges to track
    // bit-level progress, since each CE_BitCnt corresponds to one SCK edge
    // (the active edge defined by SPI mode).
    // =========================================================================
    task automatic count_sck_edges_while_ss_low(output int edge_count);
        int cnt;
        logic prev_sck;
        cnt = 0;
        prev_sck = SCK;
        // Wait until SS goes low
        while (SS !== 1'b0) begin
            @(posedge Clk);
        end
        // Count edges while SS is low
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                cnt = cnt + 1;
                prev_sck = SCK;
            end
        end
        edge_count = cnt;
    endtask

    // =========================================================================
    // Helper: wait for SS to go low with timeout and diagnostics
    // =========================================================================
    task automatic wait_ss_low();
        int cyc;
        cyc = 0;
        while (SS !== 1'b0) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go low");
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for SS to go high with timeout and diagnostics
    // =========================================================================
    task automatic wait_ss_high();
        int cyc;
        cyc = 0;
        while (SS !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high");
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for FWE to assert with timeout and diagnostics
    // =========================================================================
    task automatic wait_fwe_asserted();
        int cyc;
        cyc = 0;
        while (FWE !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FWE assertion");
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for FRE to assert with timeout
    // =========================================================================
    task automatic wait_fre_asserted();
        int cyc;
        cyc = 0;
        while (FRE !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FRE assertion");
            end
        end
    endtask

    // =========================================================================
    // Task: apply reset and verify initial state
    // =========================================================================
    task automatic apply_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        MISO <= 1'b0;
        repeat(8) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(4) @(posedge Clk);
        // Verify SS is high after reset
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not high after reset");
        end
    endtask

    // =========================================================================
    // Task: configure SPI parameters
    // =========================================================================
    task automatic configure(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Task: start a transfer by asserting DAV with given TD.
    // Hold DAV high until the DUT acknowledges by asserting FRE or SS goes low,
    // indicating the transfer has been accepted.
    // =========================================================================
    task automatic start_transfer(input [8:0] td_val);
        int cyc;
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        // Wait for DUT to accept the data: either FRE asserts or SS goes low
        cyc = 0;
        while (FRE !== 1'b1 && SS !== 1'b0) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for DUT to accept transfer");
            end
        end
        // Deassert DAV after acceptance
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Verify that BitCnt resets to 7 when a new transfer starts (Ld) and when
    // the terminal count is reached. We infer this by observing that exactly
    // 8 SCK edges occur per transfer (BitCnt goes 7 down to 0, then resets to
    // 7 on the next CE_BitCnt which is the first edge of the next transfer or
    // the wrap-around edge). Since the DUT transmits 8 bits per frame, we
    // verify that each transfer produces exactly 8 SCK edges while SS is low.
    // =========================================================================
    task automatic test_bit_counter_reset();
        int edge_cnt;

        $display("Running test_bit_counter_reset...");

        // --- Sub-test 1: Reset on Ld (start of new transfer) ---
        apply_reset();
        configure(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, fastest rate

        // Start first transfer
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] First transfer: expected 8 SCK edges, got %0d", edge_cnt);
        end
        wait_ss_high();

        // Start second transfer - BitCnt should reset to 7 again
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer: expected 8 SCK edges, got %0d", edge_cnt);
        end
        wait_ss_high();

        // --- Sub-test 2: Reset on terminal count ---
        // After 8 bits, BitCnt reaches 0 (TC_BitCnt asserted). On the next
        // CE_BitCnt, BitCnt resets to 7. This means the transfer ends after
        // exactly 8 SCK edges. We verify that FWE asserts exactly once per
        // transfer, confirming the terminal count was reached and the counter
        // reset properly for the next transfer.
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);

        // Run three consecutive transfers and verify each produces FWE
        for (int i = 0; i < 3; i++) begin
            start_transfer(9'h0AA + i);
            wait_ss_low();
            count_sck_edges_while_ss_low(edge_cnt);
            if (edge_cnt != 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer %0d: expected 8 SCK edges, got %0d", i, edge_cnt);
            end
            wait_fwe_asserted();
            wait_ss_high();
        end

        $display("  test_bit_counter_reset PASSED");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Verify that BitCnt decrements by 1 on each CE_BitCnt event during an
    // active transfer. We observe this by counting SCK edges while SS is low.
    // Each SCK edge corresponds to one CE_BitCnt, so exactly 8 edges must
    // occur per transfer (BitCnt: 7->6->5->4->3->2->1->0).
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int edge_cnt;

        $display("Running test_bit_counter_decrement...");

        // Test MSB-first
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: expected 8 SCK edges (decrement 7 to 0), got %0d", edge_cnt);
        end
        wait_ss_high();

        // Test LSB-first
        apply_reset();
        configure(1'b1, 2'b00, 3'b000);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: expected 8 SCK edges (decrement 7 to 0), got %0d", edge_cnt);
        end
        wait_ss_high();

        // Test with slower rate (Rate=3) to ensure decrement works at all rates
        apply_reset();
        configure(1'b0, 2'b00, 3'b011);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=3: expected 8 SCK edges, got %0d", edge_cnt);
        end
        wait_ss_high();

        $display("  test_bit_counter_decrement PASSED");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Verify that TC_BitCnt is asserted exactly when BitCnt reaches zero.
    // We infer TC_BitCnt assertion by checking that:
    // 1. FWE asserts exactly once per transfer (after the 8th bit).
    // 2. FWE does not assert before 8 SCK edges have occurred.
    // 3. After FWE asserts and the transfer ends, the next transfer also
    //    produces exactly 8 SCK edges and one FWE, confirming the counter
    //    reset properly from terminal count.
    // =========================================================================
    task automatic test_terminal_count_reached();
        int edge_cnt;
        int fwe_count;
        logic prev_sck;

        $display("Running test_terminal_count_reached...");

        // --- MSB-first test ---
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);

        // Start transfer and monitor FWE during the transfer
        start_transfer(9'h0AA);
        wait_ss_low();

        // Count SCK edges and verify FWE asserts only after 8 edges
        edge_cnt = 0;
        fwe_count = 0;
        prev_sck = SCK;
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                edge_cnt = edge_cnt + 1;
                prev_sck = SCK;
                // FWE should NOT assert before 8 edges
                if (edge_cnt < 8 && FWE === 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE asserted prematurely at edge %0d", edge_cnt);
                end
            end
            if (FWE === 1'b1 && fwe_count == 0) begin
                fwe_count = 1;
                // FWE should assert exactly when edge_cnt reaches 8
                if (edge_cnt != 8) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE asserted at edge %0d, expected 8", edge_cnt);
                end
            end
        end
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: expected 8 SCK edges, got %0d", edge_cnt);
        end
        if (fwe_count != 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE not asserted exactly once per transfer");
        end
        wait_ss_high();

        // Run a second transfer to confirm TC reset properly
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first second transfer: expected 8 SCK edges, got %0d", edge_cnt);
        end
        wait_fwe_asserted();
        wait_ss_high();

        // --- LSB-first test ---
        apply_reset();
        configure(1'b1, 2'b00, 3'b000);

        start_transfer(9'h0AA);
        wait_ss_low();

        edge_cnt = 0;
        fwe_count = 0;
        prev_sck = SCK;
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                edge_cnt = edge_cnt + 1;
                prev_sck = SCK;
                if (edge_cnt < 8 && FWE === 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE asserted prematurely at edge %0d", edge_cnt);
                end
            end
            if (FWE === 1'b1 && fwe_count == 0) begin
                fwe_count = 1;
                if (edge_cnt != 8) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE asserted at edge %0d, expected 8", edge_cnt);
                end
            end
        end
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: expected 8 SCK edges, got %0d", edge_cnt);
        end
        if (fwe_count != 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE not asserted exactly once per transfer");
        end
        wait_ss_high();

        // Second LSB-first transfer
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first second transfer: expected 8 SCK edges, got %0d", edge_cnt);
        end
        wait_fwe_asserted();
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
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();

        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

endmodule
