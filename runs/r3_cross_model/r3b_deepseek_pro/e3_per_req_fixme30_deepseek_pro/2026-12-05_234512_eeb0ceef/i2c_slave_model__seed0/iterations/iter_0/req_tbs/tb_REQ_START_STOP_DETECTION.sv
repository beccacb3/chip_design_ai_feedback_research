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
    // These are used only for checking, not driving.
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
            // Ensure initial state is idle (no start/stop)
            // First, generate a stop to clear any previous state
            gen_stop();
            wait_delay();
            // Now generate a start condition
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
            // Generate a stop condition
            gen_stop();
            wait_delay();
            // After stop: sta=0, sto=1, i2c_reset=1
            check_signals("stop_detected", 1'b0, 1'b1, 1'b1);
            $display("PASS: stop_detected");
        end

        // ------------------------------------------------------------
        // Scenario: low_clock_data_zero
        // Description: When SCL is low, SDA transitions do not cause
        //              start or stop detection. sta and sto remain 0,
        //              i2c_reset remains 0 (after a previous stop clears it).
        // ------------------------------------------------------------
        begin
            // First, generate a stop to clear any previous state
            gen_stop();
            wait_delay();
            // Now set SCL low
            scl = 1'b0;
            // Transition SDA from high to low while SCL is low
            sda_high();
            #10;
            sda_low();
            #10;
            wait_delay();
            // Check: no start/stop detected
            check_signals("low_clock_data_zero (SDA falling)", 1'b0, 1'b0, 1'b0);

            // Transition SDA from low to high while SCL is low
            sda_low();
            #10;
            sda_high();
            #10;
            wait_delay();
            // Check: no start/stop detected
            check_signals("low_clock_data_zero (SDA rising)", 1'b0, 1'b0, 1'b0);
            $display("PASS: low_clock_data_zero");
        end

        // ------------------------------------------------------------
        // Scenario: low_clock_data_one
        // Description: When SCL is low, SDA transitions do not cause
        //              start or stop detection even if SDA is high or low.
        //              This is essentially the same as low_clock_data_zero
        //              but explicitly checks that no false detection occurs.
        //              We'll also verify that after SCL goes high without
        //              SDA edge, no detection occurs.
        // ------------------------------------------------------------
        begin
            // Clear state with a stop
            gen_stop();
            wait_delay();
            // Set SCL low
            scl = 1'b0;
            // Drive SDA high
            sda_high();
            #10;
            // Now raise SCL while SDA is high (no edge on SDA)
            scl = 1'b1;
            #10;
            wait_delay();
            // Check: no start/stop detected
            check_signals("low_clock_data_one (SCL rise, SDA high)", 1'b0, 1'b0, 1'b0);

            // Now lower SCL again
            scl = 1'b0;
            #10;
            // Drive SDA low
            sda_low();
            #10;
            // Raise SCL while SDA is low (no edge on SDA)
            scl = 1'b1;
            #10;
            wait_delay();
            // Check: no start/stop detected
            check_signals("low_clock_data_one (SCL rise, SDA low)", 1'b0, 1'b0, 1'b0);
            $display("PASS: low_clock_data_one");
        end

        // ------------------------------------------------------------
        // Additional corner case: Verify that i2c_reset is asserted
        // during both start and stop conditions.
        // ------------------------------------------------------------
        begin
            // Generate start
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
        // stop clears sta.
        // ------------------------------------------------------------
        begin
            // Generate stop to set sto=1, sta=0
            gen_stop();
            wait_delay();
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
