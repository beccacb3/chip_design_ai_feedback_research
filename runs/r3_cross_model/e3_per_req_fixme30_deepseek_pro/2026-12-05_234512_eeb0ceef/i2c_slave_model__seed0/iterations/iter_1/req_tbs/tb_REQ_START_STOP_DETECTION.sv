`timescale 1ns / 1ps

module tb_REQ_START_STOP_DETECTION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // DUT signals
    reg  scl;
    wire sda;

    // Testbench control
    reg  tb_sda_drive;
    reg  tb_sda_value;

    // Tri-state driver for SDA
    assign sda = tb_sda_drive ? tb_sda_value : 1'bz;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal DUT signals for verification (accessed via hierarchical paths)
    wire dut_sta      = dut.sta;
    wire dut_sto      = dut.sto;
    wire dut_i2c_reset = dut.i2c_reset;

    // Task: Drive SDA high (release bus)
    task automatic sda_high();
        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
    endtask

    // Task: Drive SDA low
    task automatic sda_low();
        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b0;
    endtask

    // Task: Release SDA (high-Z)
    task automatic sda_release();
        tb_sda_drive = 1'b0;
    endtask

    // Task: Generate a start condition (SDA falling while SCL high)
    task automatic gen_start();
        scl = 1'b1;
        sda_high();
        #10;
        sda_low();
        #10;
    endtask

    // Task: Generate a stop condition (SDA rising while SCL high)
    task automatic gen_stop();
        scl = 1'b1;
        sda_low();
        #10;
        sda_high();
        #10;
    endtask

    // Task: Wait for a small settling delay
    task automatic wait_delay();
        #5;
    endtask

    // Task: Check sta, sto, i2c_reset values
    task automatic check_signals(
        input string scenario,
        input logic exp_sta,
        input logic exp_sto,
        input logic exp_i2c_reset
    );
        if (dut_sta !== exp_sta) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: sta expected %b, got %b",
                   scenario, exp_sta, dut_sta);
        end
        if (dut_sto !== exp_sto) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: sto expected %b, got %b",
                   scenario, exp_sto, dut_sto);
        end
        if (dut_i2c_reset !== exp_i2c_reset) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: i2c_reset expected %b, got %b",
                   scenario, exp_i2c_reset, dut_i2c_reset);
        end
    endtask

    // Initial block: main test sequence
    initial begin
        // Initialize signals
        scl = 1'b0;
        sda_release();
        tb_sda_drive = 1'b0;
        #20;

        // ------------------------------------------------------------
        // Scenario: start_detected
        // Description: SDA falling while SCL high sets sta, clears sto,
        //              and asserts i2c_reset.
        // ------------------------------------------------------------
        begin
            // First, generate a stop to clear any previous state, then a start
            // to establish a known baseline (sta=1, sto=0).
            gen_stop();
            wait_delay();
            gen_start();
            wait_delay();
            // After start: sta=1, sto=0, i2c_reset=1
            check_signals("start_detected", 1'b1, 1'b0, 1'b1);
            $display("PASS: start_detected");
        end

        // ------------------------------------------------------------
        // Scenario: stop_detected
        // Description: SDA rising while SCL high sets sto, clears sta,
        //              and asserts i2c_reset.
        // ------------------------------------------------------------
        begin
            // Generate a stop condition (from current start state: sta=1, sto=0)
            gen_stop();
            wait_delay();
            // After stop: sta=0, sto=1, i2c_reset=1
            check_signals("stop_detected", 1'b0, 1'b1, 1'b1);
            $display("PASS: stop_detected");
        end

        // ------------------------------------------------------------
        // Scenario: low_clock_data_zero
        // Description: When SCL is low, SDA transitions do not cause
        //              start or stop detection. The existing sta/sto
        //              state should remain unchanged.
        // ------------------------------------------------------------
        begin
            // Current state after stop_detected: sta=0, sto=1.
            // Generate a start to set sta=1, sto=0 as our baseline.
            gen_start();
            wait_delay();
            // Verify baseline: sta=1, sto=0, i2c_reset=1
            check_signals("low_clock_data_zero baseline", 1'b1, 1'b0, 1'b1);

            // Now set SCL low. i2c_reset should deassert when SCL goes low
            // (the DUT uses SCL in its reset logic; after the start pulse,
            // i2c_reset may persist briefly but will clear when conditions change).
            // We'll lower SCL and let signals settle.
            scl = 1'b0;
            #20;
            wait_delay();

            // Transition SDA from high to low while SCL is low.
            // This should NOT trigger start/stop detection.
            // sta should remain 1, sto should remain 0.
            sda_high();
            #10;
            sda_low();
            #10;
            wait_delay();
            check_signals("low_clock_data_zero (SDA falling)", 1'b1, 1'b0, 1'b0);

            // Transition SDA from low to high while SCL is low.
            // This should NOT trigger start/stop detection.
            sda_low();
            #10;
            sda_high();
            #10;
            wait_delay();
            check_signals("low_clock_data_zero (SDA rising)", 1'b1, 1'b0, 1'b0);
            $display("PASS: low_clock_data_zero");
        end

        // ------------------------------------------------------------
        // Scenario: low_clock_data_one
        // Description: When SCL rises while SDA is stable (no edge),
        //              no start or stop condition is detected.
        //              sta and sto remain unchanged.
        // ------------------------------------------------------------
        begin
            // Current state: sta=1, sto=0, SCL=0, SDA=high.
            // Raise SCL while SDA is high (no SDA edge).
            scl = 1'b1;
            #10;
            wait_delay();
            // No start/stop should be detected. sta=1, sto=0.
            check_signals("low_clock_data_one (SCL rise, SDA high)", 1'b1, 1'b0, 1'b0);

            // Now lower SCL again
            scl = 1'b0;
            #10;
            // Drive SDA low
            sda_low();
            #10;
            // Raise SCL while SDA is low (no SDA edge during SCL high)
            scl = 1'b1;
            #10;
            wait_delay();
            // No start/stop should be detected. sta=1, sto=0.
            check_signals("low_clock_data_one (SCL rise, SDA low)", 1'b1, 1'b0, 1'b0);
            $display("PASS: low_clock_data_one");
        end

        // ------------------------------------------------------------
        // Additional corner case: Verify that i2c_reset is asserted
        // during both start and stop conditions.
        // ------------------------------------------------------------
        begin
            // Generate start (from current state: SCL=1, SDA=low)
            // First bring SDA high, then generate start
            sda_high();
            #10;
            gen_start();
            wait_delay();
            if (dut_i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted after start");
            end
            // Generate stop
            gen_stop();
            wait_delay();
            if (dut_i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted after stop");
            end
            $display("PASS: i2c_reset assertion check");
        end

        // ------------------------------------------------------------
        // Additional corner case: Verify that start clears sto and
        // stop clears sta (mutual exclusion).
        // ------------------------------------------------------------
        begin
            // Generate stop to set sto=1, sta=0
            gen_stop();
            wait_delay();
            if (dut_sta !== 1'b0 || dut_sto !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] stop did not set expected state");
            end
            // Now generate start: should set sta=1, sto=0
            gen_start();
            wait_delay();
            if (dut_sta !== 1'b1 || dut_sto !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] start did not clear sto");
            end
            // Generate stop: should set sto=1, sta=0
            gen_stop();
            wait_delay();
            if (dut_sta !== 1'b0 || dut_sto !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] stop did not clear sta");
            end
            $display("PASS: start/stop mutual exclusion check");
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
