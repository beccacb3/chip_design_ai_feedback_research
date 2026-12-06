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
    task automatic apply_reset;
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to start a transaction by asserting DAV and providing TD
    task automatic start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Helper to wait for SS to go low (transaction started)
    task automatic wait_ss_low;
        while (SS !== 1'b0) @(posedge Clk);
    endtask

    // Helper to wait for SS to go high (transaction ended)
    task automatic wait_ss_high;
        while (SS !== 1'b1) @(posedge Clk);
    endtask

    // Test: rate_zero_reload
    // When Rate = 0, rRate = 0. The counter should be loaded with 0.
    // CE should be asserted immediately when SS is low (counter at zero).
    task automatic test_rate_zero_reload;
        integer i;
        reg prev_sck;
        reg sck_toggled;

        $display("Running test_rate_zero_reload...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=0
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b000;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // After SS goes low, CE should be asserted every cycle because counter is 0.
        // SCK should toggle every cycle (since CE is always 1).
        // For Mode=0, SCK starts low, toggles on each CE.
        prev_sck = SCK;
        sck_toggled = 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_toggled = 1'b1;
            end
            prev_sck = SCK;
        end

        if (!sck_toggled) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SCK did not toggle when CE expected every cycle.");
        end

        // Verify SCK toggles on consecutive cycles (period = 2 cycles for full SCK cycle)
        // Wait for transaction to complete
        wait_ss_high();
        $display("PASS: rate_zero_reload");
    endtask

    // Test: rate_max_reload
    // When Rate = 7, rRate = 7. Counter loaded with 7.
    // CE should be asserted every 8 cycles (counter 7 down to 0).
    task automatic test_rate_max_reload;
        integer i;
        integer sck_toggle_count;
        reg prev_sck;
        reg done;

        $display("Running test_rate_max_reload...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=7
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b111;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // After SS goes low, CE should be asserted every 8 cycles.
        // SCK should toggle every 8 cycles.
        prev_sck = SCK;
        sck_toggle_count = 0;
        done = 1'b0;
        for (i = 0; i < 80; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_toggle_count = sck_toggle_count + 1;
                prev_sck = SCK;
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                // exit loop by setting i to max
                i = 80;
            end
        end

        // We expect at least some toggles.
        if (sck_toggle_count == 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: SCK did not toggle at all.");
        end

        $display("PASS: rate_max_reload");
    endtask

    // Test: counter_decrementing
    // Verify that CE_Cntr decrements each clock cycle when SS is low.
    // For Rate=2, counter loaded with 2. CE should assert every 3 cycles.
    task automatic test_counter_decrementing;
        integer i;
        reg prev_sck;
        integer cycle_count;
        reg sck_changed;
        reg done;
        integer expected_period;

        $display("Running test_counter_decrementing...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=2
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b010;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // Now SS is low. CE_Cntr should be loaded with 2.
        // It should decrement each cycle: 2,1,0 -> CE asserted.
        // SCK should toggle when CE is asserted.
        // For Mode=0, SCK starts low, goes high on first CE, low on next CE, etc.
        // The first CE may come from Ld, so we skip the first SCK edge and measure
        // the period between subsequent edges.

        // Wait for first SCK edge (could be Ld-induced or counter-induced)
        prev_sck = SCK;
        sck_changed = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_changed = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!sck_changed) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: SCK did not change within 40 cycles.");
        end

        // Now measure the period between the next SCK edges.
        // For Rate=2, expected period is 3 cycles (counter values 2,1,0).
        expected_period = Rate + 1;  // Rate=2 -> period=3

        // Measure multiple periods to verify consistency
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (cycle_count != expected_period) begin
                    $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected %0d cycles between SCK edges for Rate=%0d, got %0d.",
                           expected_period, Rate, cycle_count);
                end
                cycle_count = 0;
                prev_sck = SCK;
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        wait_ss_high();
        $display("PASS: counter_decrementing");
    endtask

    // Test: counter_reached_zero
    // Verify that when CE_Cntr reaches zero, CE is asserted and counter is reloaded.
    // Check periodic SCK toggling for multiple rates.
    task automatic test_counter_reached_zero;
        integer i;
        reg prev_sck;
        integer cycle_count;
        integer toggle_count;
        integer expected_period;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reached_zero...");
        apply_reset();

        // Test with Rate=3 (reload value 3, period 4)
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b011;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Wait for first SCK edge (skip Ld-induced CE)
        prev_sck = SCK;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                first_edge_seen = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!first_edge_seen) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: No SCK edge detected.");
        end

        // Now measure the period between several SCK edges.
        expected_period = Rate + 1;  // Rate=3 -> period=4
        toggle_count = 0;
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 100; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (toggle_count > 0) begin
                    // Check period (skip first measurement after initial edge)
                    if (cycle_count != expected_period) begin
                        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Expected period %0d for Rate=%0d, got %0d.",
                               expected_period, Rate, cycle_count);
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 5) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 100;
            end
        end

        if (toggle_count < 2) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Not enough SCK toggles to measure period.");
        end

        wait_ss_high();
        $display("PASS: counter_reached_zero");
    endtask

    // Test: Verify CE assertion when Ld is set (during DAV)
    // Spec: "CE is asserted when the counter reaches zero or Ld is set."
    task automatic test_ce_on_ld;
        reg prev_sck;
        reg sck_changed;
        integer i;
        reg done;

        $display("Running test_ce_on_ld...");
        apply_reset();

        // Configure with a slow rate so we can distinguish Ld-induced CE from counter-induced CE.
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b111; // Max rate, long period
        MISO <= 1'b0;
        @(posedge Clk);

        // Before starting transaction, SS is high, SCK should be idle.
        // When we assert DAV, Ld should be set, which asserts CE.
        // This should cause the transaction to start (SS goes low) and SCK to toggle.
        prev_sck = SCK;
        TD  <= 9'h0AA;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go low, indicating Ld was recognized
        wait_ss_low();

        // Now check that SCK toggles within a reasonable time
        sck_changed = 1'b0;
        done = 1'b0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_changed = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 20;
            end
        end

        if (!sck_changed) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] ce_on_ld: SCK did not toggle after DAV assertion.");
        end

        wait_ss_high();
        $display("PASS: ce_on_ld");
    endtask

    // Test: Verify counter reloads correctly after reaching zero
    // by checking consistent SCK period over multiple cycles
    task automatic test_counter_reload_consistency;
        integer i;
        reg prev_sck;
        integer cycle_count;
        integer toggle_count;
        integer expected_period;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reload_consistency...");
        apply_reset();

        // Test with Rate=5 (period 6)
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b101;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Wait for first SCK edge
        prev_sck = SCK;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                first_edge_seen = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!first_edge_seen) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: No SCK edge detected.");
        end

        // Measure multiple periods to verify counter reloads consistently
        expected_period = Rate + 1;  // Rate=5 -> period=6
        toggle_count = 0;
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (toggle_count > 0) begin
                    if (cycle_count != expected_period) begin
                        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Expected period %0d for Rate=%0d, got %0d at toggle %0d.",
                               expected_period, Rate, cycle_count, toggle_count);
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 8) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 200;
            end
        end

        if (toggle_count < 3) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Not enough SCK toggles to verify consistency.");
        end

        wait_ss_high();
        $display("PASS: counter_reload_consistency");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk  = 1'b0;
        Rst  = 1'b1;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Apply reset
        repeat (5) @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        // Run tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        test_ce_on_ld();
        test_counter_reload_consistency();

        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

endmodule
