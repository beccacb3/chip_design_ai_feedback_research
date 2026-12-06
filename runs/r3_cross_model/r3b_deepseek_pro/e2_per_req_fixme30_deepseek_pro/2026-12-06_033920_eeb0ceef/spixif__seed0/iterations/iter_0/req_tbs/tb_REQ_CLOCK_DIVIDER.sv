module tb_REQ_CLOCK_DIVIDER;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    reg  [8:0] TD;
    reg        MISO;
    wire       FRE;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;

    // Instantiate DUT
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .TD   (TD),
        .MISO (MISO),
        .FRE  (FRE),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to start a transaction by asserting DAV and providing TD
    // This will cause Ld to be asserted internally, which triggers CE assertion
    // and loads the rate counter.
    task automatic start_transaction(input [8:0] data);
        TD  <= data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'b0;
    endtask

    // Helper to wait for SS to go low (transaction started)
    task automatic wait_ss_low();
        while (SS !== 1'b0) @(posedge Clk);
    endtask

    // Helper to wait for SS to go high (transaction ended)
    task automatic wait_ss_high();
        while (SS !== 1'b1) @(posedge Clk);
    endtask

    // Expected CE behavior:
    // CE is asserted when Ld=1 (during DAV) or when CE_Cntr reaches 0.
    // CE_Cntr is loaded with rRate when CE is asserted.
    // When SS=0, CE_Cntr decrements each clock cycle.
    // We cannot directly observe CE or CE_Cntr, but we can observe SCK toggling
    // and SS behavior to infer the clock divider operation.
    //
    // SCK toggles based on CE_SCK which is derived from CE and mode.
    // For simplicity, we use Mode=0 (CPOL=0, CPHA=0) where SCK is normally low
    // and toggles on CE edges. This makes SCK frequency directly related to CE rate.
    //
    // With Mode=0:
    //   SCK_Lvl = 0, SCK_Inv = 0, COS_SCK_Lvl = 0
    //   CE_SCK = CE
    //   When CE=1, SCK toggles.
    // So SCK period = 2 * CE period.
    // CE period = (rRate + 1) * Clk period when SS=0.
    // We can measure SCK period to verify the divider.

    // Task to measure number of Clk cycles between two SCK edges
    task automatic measure_sck_half_period(input int expected_clks,
                                           input int tolerance,
                                           input string context);
        int count;
        count = 0;
        // Wait for SCK edge
        @(posedge Clk);
        // Wait for SCK to change to the target level
        // We'll measure from posedge SCK to negedge SCK (half period)
        while (SCK !== 1'b1) @(posedge Clk);
        // Now SCK is high, count until SCK goes low
        count = 0;
        while (SCK !== 1'b0) begin
            @(posedge Clk);
            count++;
            if (count > expected_clks + tolerance + 10) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] %s: SCK half period too long", context);
            end
        end
        if (count < expected_clks - tolerance || count > expected_clks + tolerance) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] %s: SCK half period mismatch. Expected ~%0d, got %0d",
                    context, expected_clks, count);
        end
    endtask

    // Test: rate_zero_reload
    task automatic test_rate_zero_reload();
        int expected_half;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=0
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b000;
        MISO <= 1'b0;

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=0, rRate=0. CE_Cntr loaded with 0.
        // CE asserted immediately when loaded (since CE = (Ld | (CE_Cntr == 0))).
        // Then CE_Cntr reloaded with 0 again, so CE asserted every clock.
        // SCK toggles every clock (CE_SCK=CE), so SCK period = 2 Clk periods.
        // Half period = 1 Clk period.
        expected_half = 1;
        measure_sck_half_period(expected_half, 0, "rate_zero_reload");

        wait_ss_high();
        $display("PASS: rate_zero_reload");
    endtask

    // Test: rate_max_reload
    task automatic test_rate_max_reload();
        int expected_half;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=7 (max)
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b111;
        MISO <= 1'b0;

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=7, rRate=7. CE_Cntr loaded with 7.
        // CE_Cntr decrements: 7,6,5,4,3,2,1,0 -> CE asserted when 0.
        // CE period = 8 Clk cycles. SCK half period = 8 Clk cycles.
        expected_half = 8;
        measure_sck_half_period(expected_half, 0, "rate_max_reload");

        wait_ss_high();
        $display("PASS: rate_max_reload");
    endtask

    // Test: counter_decrementing
    // Verify that the counter actually decrements by checking SCK period
    // for a mid-range rate value.
    task automatic test_counter_decrementing();
        int expected_half;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=3
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b011;
        MISO <= 1'b0;

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=3, rRate=3. CE_Cntr loaded with 3.
        // CE period = 4 Clk cycles. SCK half period = 4 Clk cycles.
        expected_half = 4;
        measure_sck_half_period(expected_half, 0, "counter_decrementing");

        wait_ss_high();
        $display("PASS: counter_decrementing");
    endtask

    // Test: counter_reached_zero
    // Verify that when counter reaches zero, CE is asserted and counter reloads.
    // We can observe this by checking that SCK continues toggling with consistent period
    // throughout the entire transaction (multiple SCK cycles).
    task automatic test_counter_reached_zero();
        int expected_half;
        int i;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=2
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b010;
        MISO <= 1'b0;

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=2, rRate=2. CE period = 3 Clk cycles. SCK half period = 3 Clk cycles.
        expected_half = 3;

        // Measure multiple SCK half periods to ensure consistent reload
        for (i = 0; i < 4; i++) begin
            measure_sck_half_period(expected_half, 0, $sformatf("counter_reached_zero cycle %0d", i));
        end

        wait_ss_high();
        $display("PASS: counter_reached_zero");
    endtask

    // Test: counter_only_decrements_when_SS_asserted
    // Verify that CE_Cntr does not decrement when SS is high (inactive).
    // After a transaction completes (SS goes high), starting a new transaction
    // should reload the counter fresh, not continue from a decremented value.
    task automatic test_counter_only_decrements_when_SS_asserted();
        int expected_half;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=4
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b100;
        MISO <= 1'b0;

        // First transaction
        start_transaction(9'h0AA);
        wait_ss_low();
        // Let it run a bit
        repeat (20) @(posedge Clk);
        wait_ss_high();

        // Wait some cycles with SS high
        repeat (10) @(posedge Clk);

        // Second transaction
        start_transaction(9'h0BB);
        wait_ss_low();

        // With Rate=4, rRate=4. CE period = 5 Clk cycles. SCK half period = 5 Clk cycles.
        expected_half = 5;
        measure_sck_half_period(expected_half, 0, "counter_only_decrements_when_SS_asserted");

        wait_ss_high();
        $display("PASS: counter_only_decrements_when_SS_asserted");
    endtask

    // Test: Ld_asserts_CE_during_SS_high
    // When DAV is asserted (Ld=1), CE should be asserted even if SS is high.
    // This loads the counter. We can verify by starting a transaction and checking
    // that the first SCK edge occurs at the correct time (counter loaded properly).
    task automatic test_Ld_asserts_CE_during_SS_high();
        int expected_half;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=5
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b101;
        MISO <= 1'b0;

        // Start transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=5, rRate=5. CE period = 6 Clk cycles. SCK half period = 6 Clk cycles.
        expected_half = 6;
        measure_sck_half_period(expected_half, 0, "Ld_asserts_CE_during_SS_high");

        wait_ss_high();
        $display("PASS: Ld_asserts_CE_during_SS_high");
    endtask

    // Test: rate_change_during_transaction
    // Rate inputs are sampled only when CE is asserted (Ld or counter zero).
    // Changing Rate during a transaction should not affect current counter operation
    // until next reload.
    task automatic test_rate_change_during_transaction();
        int expected_half_initial;
        int expected_half_new;
        apply_reset();

        // Configure for Mode=0, LSB=0, Rate=1
        Mode <= 2'b00;
        LSB <= 1'b0;
        Rate <= 3'b001;
        MISO <= 1'b0;

        // Start transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // With Rate=1, rRate=1. CE period = 2 Clk cycles. SCK half period = 2 Clk cycles.
        expected_half_initial = 2;
        measure_sck_half_period(expected_half_initial, 0, "rate_change_during_transaction initial");

        // Change Rate mid-transaction
        Rate <= 3'b110; // rRate=6, CE period=7, SCK half period=7
        // The change should not take effect until next reload (counter reaches 0 or Ld).
        // So the next SCK half period should still be 2.
        measure_sck_half_period(expected_half_initial, 0, "rate_change_during_transaction after change");

        // After the current counter expires and reloads, the new rate should take effect.
        // We'll wait for a few SCK cycles and then measure again.
        // Actually, the counter reloads every CE assertion. Since we changed Rate,
        // the next reload will pick up the new Rate. We can measure after a couple cycles.
        // Wait for at least one full SCK cycle to ensure reload happened.
        repeat (10) @(posedge Clk);
        // Now measure again - should be new rate
        expected_half_new = 7;
        measure_sck_half_period(expected_half_new, 0, "rate_change_during_transaction new rate");

        wait_ss_high();
        $display("PASS: rate_change_during_transaction");
    endtask

    // Initial block to run all tests
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 1'b0;
        TD = 9'b0;
        MISO = 1'b0;

        // Wait for reset to propagate
        repeat (5) @(posedge Clk);

        // Run tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        test_counter_only_decrements_when_SS_asserted();
        test_Ld_asserts_CE_during_SS_high();
        test_rate_change_during_transaction();

        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

endmodule
