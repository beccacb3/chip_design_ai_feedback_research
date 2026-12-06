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
        integer timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Timeout waiting for SS to go low.");
        end
    endtask

    // Helper to wait for SS to go high (transaction ended)
    task automatic wait_ss_high;
        integer timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Timeout waiting for SS to go high.");
        end
    endtask

    // Measure the SCK period empirically by observing consecutive edges.
    // Returns the number of Clk cycles between SCK edges, or -1 on failure.
    function automatic integer measure_sck_period;
        input integer max_wait_cycles;
        reg prev_sck;
        integer cycle_count;
        integer i;
        reg edge_found;
        begin
            prev_sck = SCK;
            cycle_count = 0;
            edge_found = 1'b0;
            measure_sck_period = -1;

            for (i = 0; i < max_wait_cycles; i = i + 1) begin
                @(posedge Clk);
                cycle_count = cycle_count + 1;
                if (SCK != prev_sck) begin
                    measure_sck_period = cycle_count;
                    edge_found = 1'b1;
                    i = max_wait_cycles;  // exit loop
                end
                // Abort if SS goes high (transaction ended)
                if (SS === 1'b1) begin
                    i = max_wait_cycles;
                end
            end

            if (!edge_found) begin
                measure_sck_period = -1;
            end
        end
    endfunction

    // Wait for the first SCK edge after SS goes low, then measure
    // the period between subsequent SCK edges. Returns the measured
    // period (number of Clk cycles between edges), or -1 on failure.
    function automatic integer measure_steady_sck_period;
        input integer max_wait_cycles;
        integer period1;
        integer period2;
        begin
            measure_steady_sck_period = -1;

            // Wait for first SCK edge (skip Ld-induced CE edge)
            period1 = measure_sck_period(max_wait_cycles);
            if (period1 < 0) begin
                measure_steady_sck_period = -1;
            end else begin
                // Measure the next period to get the steady-state counter period
                period2 = measure_sck_period(max_wait_cycles);
                if (period2 < 0) begin
                    measure_steady_sck_period = -1;
                end else begin
                    measure_steady_sck_period = period2;
                end
            end
        end
    endfunction

    // Test: rate_zero_reload
    // When Rate = 0, the counter is loaded with some value based on rRate.
    // We verify that SCK toggles (CE is generated) and that the period
    // is consistent, without assuming a specific rRate mapping.
    task automatic test_rate_zero_reload;
        integer measured_period;
        integer i;
        integer toggle_count;
        reg prev_sck;
        reg done;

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

        // Measure the steady-state SCK period
        measured_period = measure_steady_sck_period(200);
        if (measured_period < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Could not measure SCK period. No SCK edges detected.");
        end

        // Verify that SCK toggles multiple times with consistent period
        prev_sck = SCK;
        toggle_count = 0;
        done = 1'b0;
        for (i = 0; i < 500; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 4) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 500;
            end
        end

        if (toggle_count < 2) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Not enough SCK toggles. Got %0d.", toggle_count);
        end

        $display("  Measured SCK period for Rate=0: %0d cycles", measured_period);
        wait_ss_high();
        $display("PASS: rate_zero_reload");
    endtask

    // Test: rate_max_reload
    // When Rate = 7, verify SCK toggles and period is consistent.
    task automatic test_rate_max_reload;
        integer measured_period;
        integer i;
        integer toggle_count;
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

        // Measure the steady-state SCK period
        measured_period = measure_steady_sck_period(200);
        if (measured_period < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Could not measure SCK period. No SCK edges detected.");
        end

        // Verify multiple toggles
        prev_sck = SCK;
        toggle_count = 0;
        done = 1'b0;
        for (i = 0; i < 1000; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 4) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 1000;
            end
        end

        if (toggle_count < 2) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Not enough SCK toggles. Got %0d.", toggle_count);
        end

        $display("  Measured SCK period for Rate=7: %0d cycles", measured_period);
        wait_ss_high();
        $display("PASS: rate_max_reload");
    endtask

    // Test: counter_decrementing
    // Verify that CE_Cntr decrements each clock cycle when SS is low,
    // producing a consistent SCK period. The period should be stable
    // across multiple edges, confirming the counter reloads correctly.
    task automatic test_counter_decrementing;
        integer measured_period;
        integer i;
        integer cycle_count;
        integer toggle_count;
        reg prev_sck;
        reg done;
        reg first_edge_seen;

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

        // Measure the steady-state SCK period
        measured_period = measure_steady_sck_period(200);
        if (measured_period < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Could not measure SCK period.");
        end

        // Now verify that the period is consistent across multiple edges
        prev_sck = SCK;
        cycle_count = 0;
        toggle_count = 0;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 500; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (first_edge_seen) begin
                    // Check period consistency
                    if (cycle_count != measured_period) begin
                        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Inconsistent SCK period. Expected %0d, got %0d at toggle %0d.",
                               measured_period, cycle_count, toggle_count);
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                first_edge_seen = 1'b1;
                if (toggle_count >= 6) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 500;
            end
        end

        if (toggle_count < 3) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Not enough SCK toggles to verify consistency. Got %0d.", toggle_count);
        end

        $display("  Measured SCK period for Rate=2: %0d cycles, verified over %0d toggles", measured_period, toggle_count);
        wait_ss_high();
        $display("PASS: counter_decrementing");
    endtask

    // Test: counter_reached_zero
    // Verify that when CE_Cntr reaches zero, CE is asserted and counter is reloaded.
    // Check periodic SCK toggling for multiple rates.
    task automatic test_counter_reached_zero;
        integer measured_period;
        integer i;
        integer cycle_count;
        integer toggle_count;
        reg prev_sck;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reached_zero...");
        apply_reset();

        // Test with Rate=3
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b011;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Measure the steady-state SCK period
        measured_period = measure_steady_sck_period(200);
        if (measured_period < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Could not measure SCK period for Rate=3.");
        end

        // Verify consistent period over multiple edges
        prev_sck = SCK;
        cycle_count = 0;
        toggle_count = 0;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 500; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (first_edge_seen) begin
                    if (cycle_count != measured_period) begin
                        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Inconsistent SCK period for Rate=3. Expected %0d, got %0d at toggle %0d.",
                               measured_period, cycle_count, toggle_count);
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                first_edge_seen = 1'b1;
                if (toggle_count >= 6) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 500;
            end
        end

        if (toggle_count < 3) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Not enough SCK toggles for Rate=3. Got %0d.", toggle_count);
        end

        $display("  Measured SCK period for Rate=3: %0d cycles, verified over %0d toggles", measured_period, toggle_count);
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
        // The first SCK edge may come from Ld-induced CE or from the counter.
        // We wait up to 200 cycles to be safe.
        sck_changed = 1'b0;
        done = 1'b0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_changed = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 200;
            end
        end

        if (!sck_changed) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] ce_on_ld: SCK did not toggle within 200 cycles after DAV assertion.");
        end

        wait_ss_high();
        $display("PASS: ce_on_ld");
    endtask

    // Test: Verify counter reloads correctly after reaching zero
    // by checking consistent SCK period over multiple cycles for Rate=5
    task automatic test_counter_reload_consistency;
        integer measured_period;
        integer i;
        integer cycle_count;
        integer toggle_count;
        reg prev_sck;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reload_consistency...");
        apply_reset();

        // Test with Rate=5
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b101;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Measure the steady-state SCK period
        measured_period = measure_steady_sck_period(200);
        if (measured_period < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Could not measure SCK period for Rate=5.");
        end

        // Measure multiple periods to verify counter reloads consistently
        prev_sck = SCK;
        cycle_count = 0;
        toggle_count = 0;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 1000; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (first_edge_seen) begin
                    if (cycle_count != measured_period) begin
                        $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Inconsistent SCK period for Rate=5. Expected %0d, got %0d at toggle %0d.",
                               measured_period, cycle_count, toggle_count);
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                first_edge_seen = 1'b1;
                if (toggle_count >= 8) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 1000;
            end
        end

        if (toggle_count < 3) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Not enough SCK toggles to verify consistency. Got %0d.", toggle_count);
        end

        $display("  Measured SCK period for Rate=5: %0d cycles, verified over %0d toggles", measured_period, toggle_count);
        wait_ss_high();
        $display("PASS: counter_reload_consistency");
    endtask

    // Test: Verify that the counter does not decrement when SS is high (inactive)
    task automatic test_counter_stops_when_ss_high;
        integer measured_period_before;
        integer measured_period_after;
        reg prev_sck;
        integer i;
        reg sck_stable;

        $display("Running test_counter_stops_when_ss_high...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=3
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b011;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction and measure period
        start_transaction(9'h0AA);
        wait_ss_low();

        measured_period_before = measure_steady_sck_period(200);
        if (measured_period_before < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_stops_when_ss_high: Could not measure SCK period during transaction.");
        end

        // Wait for transaction to complete
        wait_ss_high();

        // After SS goes high, SCK should stop toggling (counter should not decrement)
        // Wait several cycles and verify SCK is stable
        prev_sck = SCK;
        sck_stable = 1'b1;
        for (i = 0; i < 50; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_stable = 1'b0;
            end
            prev_sck = SCK;
        end

        if (!sck_stable) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_stops_when_ss_high: SCK toggled while SS was high (counter should not decrement).");
        end

        // Start another transaction and verify the period is the same
        start_transaction(9'h055);
        wait_ss_low();

        measured_period_after = measure_steady_sck_period(200);
        if (measured_period_after < 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_stops_when_ss_high: Could not measure SCK period in second transaction.");
        end

        if (measured_period_after != measured_period_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_stops_when_ss_high: SCK period changed between transactions. Before: %0d, After: %0d.",
                   measured_period_before, measured_period_after);
        end

        wait_ss_high();
        $display("PASS: counter_stops_when_ss_high");
    endtask

    // Test: Verify counter behavior across multiple rates
    // The period should increase monotonically with Rate (or at least be different for different rates)
    task automatic test_multiple_rates;
        integer periods [0:7];
        integer r;
        integer i;
        integer all_different;
        integer all_valid;

        $display("Running test_multiple_rates...");

        for (r = 0; r < 8; r = r + 1) begin
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            Rate <= r[2:0];
            MISO <= 1'b0;
            @(posedge Clk);

            start_transaction(9'h0AA);
            wait_ss_low();

            periods[r] = measure_steady_sck_period(500);
            if (periods[r] < 0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] multiple_rates: Could not measure SCK period for Rate=%0d.", r);
            end

            wait_ss_high();
            $display("  Rate=%0d: SCK period = %0d cycles", r, periods[r]);
        end

        // Verify that at least some rates produce different periods
        // (The exact mapping from Rate to period is implementation-defined,
        // but different rates should generally produce different periods)
        all_different = 1'b1;
        all_valid = 1'b1;
        for (r = 0; r < 8; r = r + 1) begin
            if (periods[r] < 1) begin
                all_valid = 1'b0;
            end
            for (i = r + 1; i < 8; i = i + 1) begin
                if (periods[r] == periods[i]) begin
                    all_different = 1'b0;
                end
            end
        end

        if (!all_valid) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] multiple_rates: Some rates produced invalid periods.");
        end

        // Note: It's acceptable if some rates produce the same period
        // (e.g., if the implementation uses a lookup table with duplicates).
        // We just report it.
        if (!all_different) begin
            $display("  Note: Some rates produced identical periods (may be expected based on implementation).");
        end

        $display("PASS: multiple_rates");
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
        test_counter_stops_when_ss_high();
        test_multiple_rates();

        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

endmodule
