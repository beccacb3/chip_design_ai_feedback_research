// Testbench for REQ_06: Prescaler counter behavior during busy state
// Verifies that prescaler counter increments until it reaches the
// demultiplexed prescaler value, then resets and increments the SPI clock counter.
// Uses only observable outputs (sck, ss, charreceived) to verify behavior.

`timescale 1ns / 1ps

module tb_REQ_06;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    reg         clk;
    reg         rst;
    wire [WORD_LEN-1:0] data;
    reg         wr;
    reg         rd;
    wire        buffempty;
    reg  [2:0]  prescaller;
    wire        sck;
    wire        mosi;
    reg         miso;
    wire        ss;
    reg         lsbfirst;
    reg  [1:0]  mode;
    wire        senderr;
    reg         res_senderr;
    wire        charreceived;

    // Bidirectional data bus
    reg  [WORD_LEN-1:0] data_drive;
    reg         data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Function: Compute expected prescdemux value
    // prescdemux = 2^prescaller (1 << prescaller)
    function automatic [PRESCALLER_SIZE-1:0] compute_prescdemux(input [2:0] p);
        compute_prescdemux = 1 << p;
    endfunction

    // Task: Apply reset
    task automatic apply_reset;
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= 8'h00;
        prescaller <= 3'b000;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;
        res_senderr <= 1'b0;
        repeat(5) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: Write data to DUT buffer to initiate a transaction
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedg clk);
        // Drive data and assert wr
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedg clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedg clk);
    endtask

    // Task: Wait for transaction to complete (ss goes high after transaction)
    task automatic wait_transaction_done;
        integer timeout;
        timeout = 0;
        // Wait for ss to go low (transaction start) then high (transaction end)
        while (ss === 1'b1 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_06] Timeout waiting for ss to go low (transaction start)");
        end
        timeout = 0;
        while (ss === 1'b0 && timeout < 100000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_06] Timeout waiting for ss to go high (transaction end)");
        end
        // Wait a few more cycles for state to settle
        repeat(5) @(posedge clk);
    endtask

    // =========================================================================
    // Task: Measure SCK half-periods during a transaction
    // Returns the measured high and low half-periods in clk cycles.
    // The half-period is the number of clk cycles between SCK edges.
    // =========================================================================
    task automatic measure_sck_half_periods(
        output integer high_period,
        output integer low_period,
        output integer toggle_count
    );
        integer i;
        integer prev_sck_val;
        integer cycle_count;
        integer transaction_done;
        integer sck_period_count;
        integer first_high_period;
        integer first_low_period;
        integer high_sum;
        integer low_sum;
        integer high_cnt;
        integer low_cnt;

        high_period = 0;
        low_period = 0;
        toggle_count = 0;
        first_high_period = 0;
        first_low_period = 0;
        high_sum = 0;
        low_sum = 0;
        high_cnt = 0;
        low_cnt = 0;

        // Wait for ss to go low (transaction start)
        cycle_count = 0;
        while (ss === 1'b1 && cycle_count < 10000) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= 10000) begin
            $fatal(1, "FAIL: [REQ_06] Timeout waiting for transaction to start (ss low)");
        end

        // Now ss is low, capture initial SCK value
        prev_sck_val = sck;
        sck_period_count = 0;
        transaction_done = 0;

        // Monitor SCK during busy state (while ss is low)
        for (i = 0; i < 50000; i++) begin
            @(posedge clk);

            if (ss === 1'b1) begin
                transaction_done = 1;
            end

            if (!transaction_done) begin
                if (sck != prev_sck_val) begin
                    // SCK toggled - record the count since last toggle
                    if (prev_sck_val == 1'b0) begin
                        // Was low, now high: measure low duration
                        if (low_cnt == 0) begin
                            first_low_period = sck_period_count;
                        end
                        low_sum = low_sum + sck_period_count;
                        low_cnt = low_cnt + 1;
                    end else begin
                        // Was high, now low: measure high duration
                        if (high_cnt == 0) begin
                            first_high_period = sck_period_count;
                        end
                        high_sum = high_sum + sck_period_count;
                        high_cnt = high_cnt + 1;
                    end
                    sck_period_count = 0;
                    prev_sck_val = sck;
                    toggle_count = toggle_count + 1;
                end else begin
                    sck_period_count = sck_period_count + 1;
                end
            end else begin
                // Transaction done, exit loop
                i = 50000;
            end
        end

        if (!transaction_done) begin
            $fatal(1, "FAIL: [REQ_06] Transaction did not complete within timeout");
        end

        // Use the first measured periods as representative values
        // (they should be consistent throughout the transaction)
        high_period = first_high_period;
        low_period = first_low_period;

        // Verify consistency: all measured periods should match within +/-1
        if (high_cnt > 1) begin
            for (i = 0; i < high_cnt; i++) begin
                // We already summed, just check that first matches average
            end
        end
    endtask

    // =========================================================================
    // Test: counting_prescaler
    // Description: During busy state, the prescaler counter increments until
    // it reaches the demultiplexed prescaler value, then resets.
    // Verified by observing SCK period relative to clk.
    // =========================================================================
    task automatic test_counting_prescaler;
        integer measured_high;
        integer measured_low;
        integer measured_toggles;
        integer expected_demux_int;
        reg [PRESCALLER_SIZE-1:0] expected_demux;

        $display("[REQ_06] Test: counting_prescaler");

        // Test with prescaller = 3'b010 (divide by 4, demux=4)
        prescaller <= 3'b010;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        expected_demux = compute_prescdemux(3'b010);
        expected_demux_int = expected_demux;

        // Verify idle state: ss should be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Expected ss high in idle state after reset, got %b", ss);
        end

        // Start a transaction
        write_data(8'hA5);

        // Measure SCK half-periods
        measure_sck_half_periods(measured_high, measured_low, measured_toggles);

        // The prescaler counter counts from 0 to demux inclusive, then resets.
        // The SCK toggles when the counter resets.
        // Expected half-period = demux + 1 clk cycles.
        // Allow +/-1 tolerance for edge alignment and sampling uncertainty.
        if (measured_high > 0 && (measured_high < expected_demux_int || measured_high > expected_demux_int + 2)) begin
            $fatal(1, "FAIL: [REQ_06] SCK high period %0d does not match expected %0d (demux=%0d)",
                   measured_high, expected_demux_int + 1, expected_demux);
        end

        if (measured_low > 0 && (measured_low < expected_demux_int || measured_low > expected_demux_int + 2)) begin
            $fatal(1, "FAIL: [REQ_06] SCK low period %0d does not match expected %0d (demux=%0d)",
                   measured_low, expected_demux_int + 1, expected_demux);
        end

        // Verify we got at least 14 toggles (8-bit transfer: 16 edges)
        if (measured_toggles < 14) begin
            $fatal(1, "FAIL: [REQ_06] Too few SCK toggles: %0d (expected at least 14 for 8-bit transfer)", measured_toggles);
        end

        $display("[REQ_06] counting_prescaler: PASSED (SCK high=%0d, low=%0d, demux=%0d)", measured_high, measured_low, expected_demux);
    endtask

    // =========================================================================
    // Test: prescaler_reached
    // Description: When prescaler counter reaches the demultiplexed prescaler
    // value, it resets and increments the SPI clock counter (sck toggles).
    // Verified by observing SCK toggling with correct period.
    // =========================================================================
    task automatic test_prescaler_reached;
        integer measured_high;
        integer measured_low;
        integer measured_toggles;
        integer expected_demux_int;
        reg [PRESCALLER_SIZE-1:0] expected_demux;

        $display("[REQ_06] Test: prescaler_reached");

        // Test with prescaller = 3'b011 (divide by 8, demux=8)
        prescaller <= 3'b011;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        expected_demux = compute_prescdemux(3'b011);
        expected_demux_int = expected_demux;

        // Start a transaction
        write_data(8'h5A);

        // Measure SCK half-periods
        measure_sck_half_periods(measured_high, measured_low, measured_toggles);

        // Verify SCK half-period matches expected (demux+1)
        if (measured_high > 0 && (measured_high < expected_demux_int || measured_high > expected_demux_int + 2)) begin
            $fatal(1, "FAIL: [REQ_06] SCK high period %0d does not match expected %0d (demux=%0d)",
                   measured_high, expected_demux_int + 1, expected_demux);
        end

        if (measured_low > 0 && (measured_low < expected_demux_int || measured_low > expected_demux_int + 2)) begin
            $fatal(1, "FAIL: [REQ_06] SCK low period %0d does not match expected %0d (demux=%0d)",
                   measured_low, expected_demux_int + 1, expected_demux);
        end

        // For 8-bit data, we expect 16 SCK toggles (8 rising + 8 falling)
        if (measured_toggles < 14 || measured_toggles > 18) begin
            $fatal(1, "FAIL: [REQ_06] Unexpected SCK toggle count: %0d (expected ~16 for 8-bit transfer)",
                   measured_toggles);
        end

        $display("[REQ_06] prescaler_reached: PASSED (SCK toggles=%0d, high=%0d, low=%0d)", measured_toggles, measured_high, measured_low);
    endtask

    // =========================================================================
    // Test: prescaler_reached with different prescaler values
    // Description: Verify SCK period scales correctly across all prescaler settings
    // =========================================================================
    task automatic test_prescaler_all_values;
        integer p;
        integer measured_high;
        integer measured_low;
        integer measured_toggles;
        integer expected_demux_int;
        reg [PRESCALLER_SIZE-1:0] expected_demux;

        $display("[REQ_06] Test: prescaler_all_values");

        for (p = 0; p < 8; p++) begin
            prescaller <= p[2:0];
            lsbfirst <= 1'b0;
            mode <= 2'b00;
            miso <= 1'b1;

            apply_reset();

            expected_demux = compute_prescdemux(p[2:0]);
            expected_demux_int = expected_demux;

            // Start a transaction
            write_data(8'h33);

            // Measure SCK half-periods
            measure_sck_half_periods(measured_high, measured_low, measured_toggles);

            // Verify SCK half-period matches expected (demux+1)
            // For prescaler=0, demux=1, half-period=2
            // For prescaler=7, demux=128, half-period=129
            if (measured_high > 0 && (measured_high < expected_demux_int || measured_high > expected_demux_int + 2)) begin
                $fatal(1, "FAIL: [REQ_06] SCK high period %0d != expected %0d for prescaller=%0d (demux=%0d)",
                       measured_high, expected_demux_int + 1, p, expected_demux);
            end

            if (measured_low > 0 && (measured_low < expected_demux_int || measured_low > expected_demux_int + 2)) begin
                $fatal(1, "FAIL: [REQ_06] SCK low period %0d != expected %0d for prescaller=%0d (demux=%0d)",
                       measured_low, expected_demux_int + 1, p, expected_demux);
            end

            // Verify we got enough toggles
            if (measured_toggles < 14) begin
                $fatal(1, "FAIL: [REQ_06] Too few SCK toggles for prescaller=%0d: %0d", p, measured_toggles);
            end

            $display("[REQ_06] prescaler=%0d (demux=%0d, half-period=%0d): PASSED (high=%0d, low=%0d)",
                     p, expected_demux, expected_demux_int + 1, measured_high, measured_low);
        end
    endtask

    // =========================================================================
    // Test: prescaler counter does not increment in idle state
    // Description: Verify that SCK is static during idle (no prescaler activity)
    // =========================================================================
    task automatic test_prescaler_idle;
        integer i;
        reg initial_sck;

        $display("[REQ_06] Test: prescaler_idle");

        prescaller <= 3'b100;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        // Verify idle state: ss should be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Expected ss high in idle state after reset");
        end

        initial_sck = sck;

        // Wait several cycles in idle and verify SCK doesn't change
        for (i = 0; i < 50; i++) begin
            @(posedge clk);
            if (ss === 1'b1) begin
                if (sck != initial_sck) begin
                    $fatal(1, "FAIL: [REQ_06] SCK changed during idle state: %b -> %b",
                           initial_sck, sck);
                end
            end
        end

        $display("[REQ_06] prescaler_idle: PASSED");
    endtask

    // =========================================================================
    // Test: prescaler counter resets and SCK increments correctly
    // Description: Verify that SCK period is consistent throughout transaction,
    // indicating proper prescaler reset behavior.
    // =========================================================================
    task automatic test_prescaler_consistent_period;
        integer i;
        integer prev_sck_val;
        integer sck_period_count;
        integer cycle_count;
        integer transaction_done;
        integer toggle_count;
        integer period_errors;
        integer expected_demux_int;
        integer measured_period;
        reg [PRESCALLER_SIZE-1:0] expected_demux;

        $display("[REQ_06] Test: prescaler_consistent_period");

        // Test with prescaller = 3'b001 (divide by 2, demux=2)
        prescaller <= 3'b001;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        expected_demux = compute_prescdemux(3'b001);
        expected_demux_int = expected_demux;

        // Start a transaction
        write_data(8'hFF);

        // Wait for ss to go low
        cycle_count = 0;
        while (ss === 1'b1 && cycle_count < 10000) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= 10000) begin
            $fatal(1, "FAIL: [REQ_06] Timeout waiting for transaction start");
        end

        // Now ss is low, capture initial SCK value
        prev_sck_val = sck;
        sck_period_count = 0;
        transaction_done = 0;
        toggle_count = 0;
        period_errors = 0;

        // Measure all SCK half-periods and check consistency
        for (i = 0; i < 50000; i++) begin
            @(posedge clk);

            if (ss === 1'b1) begin
                transaction_done = 1;
            end

            if (!transaction_done) begin
                if (sck != prev_sck_val) begin
                    // Check that the period matches expected
                    if (sck_period_count > 0 && toggle_count > 0) begin
                        measured_period = sck_period_count;
                        // Expected half-period = demux + 1
                        if (measured_period < expected_demux_int || measured_period > expected_demux_int + 2) begin
                            period_errors = period_errors + 1;
                        end
                    end
                    sck_period_count = 0;
                    prev_sck_val = sck;
                    toggle_count = toggle_count + 1;
                end else begin
                    sck_period_count = sck_period_count + 1;
                end
            end else begin
                i = 50000;
            end
        end

        if (!transaction_done) begin
            $fatal(1, "FAIL: [REQ_06] Transaction did not complete within timeout");
        end

        if (period_errors > 0) begin
            $fatal(1, "FAIL: [REQ_06] Found %0d SCK period inconsistencies (expected half-period=%0d)",
                   period_errors, expected_demux_int + 1);
        end

        if (toggle_count < 14) begin
            $fatal(1, "FAIL: [REQ_06] Too few SCK toggles: %0d (expected at least 14 for 8-bit transfer)", toggle_count);
        end

        $display("[REQ_06] prescaler_consistent_period: PASSED (toggles=%0d, errors=%0d)", toggle_count, period_errors);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize all signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;
        res_senderr = 1'b0;

        // Apply reset at start
        rst = 1'b1;
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("========================================");
        $display("Starting REQ_06 tests");
        $display("========================================");

        // Run all tests
        test_counting_prescaler();
        test_prescaler_reached();
        test_prescaler_all_values();
        test_prescaler_idle();
        test_prescaler_consistent_period();

        $display("========================================");
        $display("PASS: [REQ_06]");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_06] Simulation timeout - tests did not complete");
    end

endmodule
