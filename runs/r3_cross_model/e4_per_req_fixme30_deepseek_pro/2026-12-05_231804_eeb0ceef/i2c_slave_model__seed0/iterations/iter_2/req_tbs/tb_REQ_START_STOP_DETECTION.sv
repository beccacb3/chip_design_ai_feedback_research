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
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal DUT signals for verification (via hierarchical access)
    wire dut_sta;
    wire dut_sto;
    wire dut_i2c_reset;

    assign dut_sta       = dut.sta;
    assign dut_sto       = dut.sto;
    assign dut_i2c_reset = dut.i2c_reset;

    // Task: drive SDA with a value
    task drive_sda;
        input reg value;
        begin
            tb_sda_drive = 1'b1;
            tb_sda_value = value;
        end
    endtask

    // Task: release SDA (high-Z)
    task release_sda;
        begin
            tb_sda_drive = 1'b0;
        end
    endtask

    // Task: generate a start condition (SDA falling while SCL high)
    task gen_start;
        begin
            // Ensure SCL is high and SDA is high before start
            scl = 1'b1;
            drive_sda(1'b1);
            #10;
            // SDA falling while SCL high
            drive_sda(1'b0);
            #10;
        end
    endtask

    // Task: generate a stop condition (SDA rising while SCL high)
    task gen_stop;
        begin
            // Ensure SCL is high and SDA is low before stop
            scl = 1'b1;
            drive_sda(1'b0);
            #10;
            // SDA rising while SCL high
            drive_sda(1'b1);
            #10;
        end
    endtask

    // Task: wait for a small delay to allow DUT to settle
    task wait_dut_settle;
        begin
            #5;
        end
    endtask

    // Task: check sta, sto, i2c_reset values
    task check_signals;
        input reg        expected_sta;
        input reg        expected_sto;
        input reg        expected_i2c_reset;
        input reg [8*80-1:0] context_str;

        reg [8*80-1:0] ctx;
        begin
            ctx = context_str;

            if (dut_sta !== expected_sta) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %0s: sta expected %b, got %b",
                       ctx, expected_sta, dut_sta);
            end
            if (dut_sto !== expected_sto) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %0s: sto expected %b, got %b",
                       ctx, expected_sto, dut_sto);
            end
            if (dut_i2c_reset !== expected_i2c_reset) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %0s: i2c_reset expected %b, got %b",
                       ctx, expected_i2c_reset, dut_i2c_reset);
            end
        end
    endtask

    // Task: initialize the bus to idle state (SCL high, SDA high)
    task init_bus;
        begin
            scl = 1'b1;
            drive_sda(1'b1);
            #20;
            // After initialization, DUT should be in idle with no start/stop detected
            // sta and sto should be 0, i2c_reset should be 0
            check_signals(1'b0, 1'b0, 1'b0, "after init");
        end
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        // Initialize
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b0;
        scl = 1'b1;

        #10;

        // Initialize bus to idle
        init_bus();

        // ----------------------------------------------------------------
        // Scenario: start_detected
        // Description: A start condition (SDA falling while SCL high) sets sta
        //              and clears sto. i2c_reset is asserted.
        // ----------------------------------------------------------------
        begin
            $display("Test: start_detected");
            // Generate start condition
            gen_start();
            wait_dut_settle();
            // After start: sta=1, sto=0, i2c_reset=1
            check_signals(1'b1, 1'b0, 1'b1, "start_detected");
            $display("  start_detected passed");
        end

        // ----------------------------------------------------------------
        // Scenario: stop_detected
        // Description: A stop condition (SDA rising while SCL high) sets sto
        //              and clears sta. i2c_reset is asserted.
        // ----------------------------------------------------------------
        begin
            $display("Test: stop_detected");
            // First, ensure we are not in a start condition.
            // Generate a stop from a state where SDA is low and SCL is high.
            // After previous start, SDA is low, SCL is high. We can directly
            // generate stop.
            gen_stop();
            wait_dut_settle();
            // After stop: sta=0, sto=1, i2c_reset=1
            check_signals(1'b0, 1'b1, 1'b1, "stop_detected");
            $display("  stop_detected passed");
        end

        // ----------------------------------------------------------------
        // Scenario: low_clock_data_zero
        // Description: When SCL is low, transitions on SDA should NOT be
        //              detected as start or stop. Specifically, SDA=0 while
        //              SCL=0 should not trigger start/stop.
        // ----------------------------------------------------------------
        begin
            $display("Test: low_clock_data_zero");
            // Return to idle first
            init_bus();

            // Set SCL low
            scl = 1'b0;
            #10;
            // Drive SDA low while SCL is low
            drive_sda(1'b0);
            #10;
            wait_dut_settle();
            // Should not detect start or stop: sta=0, sto=0, i2c_reset=0
            check_signals(1'b0, 1'b0, 1'b0, "low_clock_data_zero (SDA=0, SCL=0)");
            $display("  low_clock_data_zero passed");
        end

        // ----------------------------------------------------------------
        // Scenario: low_clock_data_one
        // Description: When SCL is low, SDA=1 should not trigger start/stop.
        // ----------------------------------------------------------------
        begin
            $display("Test: low_clock_data_one");
            // SCL is already low from previous test, SDA is low.
            // Drive SDA high while SCL is low
            drive_sda(1'b1);
            #10;
            wait_dut_settle();
            // Should not detect start or stop: sta=0, sto=0, i2c_reset=0
            check_signals(1'b0, 1'b0, 1'b0, "low_clock_data_one (SDA=1, SCL=0)");
            $display("  low_clock_data_one passed");
        end

        // Additional corner: SDA transitions while SCL high but not start/stop
        // (e.g., SDA high->high, SDA low->low) should not trigger.
        begin
            $display("Test: no_transition_during_scl_high");
            init_bus();
            // SCL high, SDA high -> keep SDA high
            scl = 1'b1;
            drive_sda(1'b1);
            #10;
            wait_dut_settle();
            check_signals(1'b0, 1'b0, 1'b0, "no_transition (SDA stays high)");

            // SCL high, SDA low -> keep SDA low (after a start, for example)
            // Generate start first
            gen_start();
            wait_dut_settle();
            // Now SDA is low, SCL is high. Keep SDA low.
            #10;
            wait_dut_settle();
            // sta should remain 1, sto 0, i2c_reset 1
            check_signals(1'b1, 1'b0, 1'b1, "no_transition (SDA stays low after start)");
            $display("  no_transition_during_scl_high passed");
        end

        // Additional corner: Multiple start/stop sequences
        begin
            $display("Test: multiple_start_stop");
            init_bus();
            // Start
            gen_start();
            wait_dut_settle();
            check_signals(1'b1, 1'b0, 1'b1, "multiple: after first start");
            // Stop
            gen_stop();
            wait_dut_settle();
            check_signals(1'b0, 1'b1, 1'b1, "multiple: after first stop");
            // Start again
            gen_start();
            wait_dut_settle();
            check_signals(1'b1, 1'b0, 1'b1, "multiple: after second start");
            // Stop again
            gen_stop();
            wait_dut_settle();
            check_signals(1'b0, 1'b1, 1'b1, "multiple: after second stop");
            $display("  multiple_start_stop passed");
        end

        // All tests passed
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end

endmodule
