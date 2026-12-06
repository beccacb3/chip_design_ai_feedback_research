module tb_REQ_START_STOP_DETECTION;

    // DUT interface
    wire scl;
    wire sda;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(7'b001_0000)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Testbench control signals
    reg scl_drv;
    reg sda_drv;
    reg sda_oe;  // 1 = testbench drives sda, 0 = DUT drives sda

    // Bidirectional sda control
    assign scl = scl_drv;
    assign sda = sda_oe ? sda_drv : 1'bz;

    // Internal DUT signal access for verification
    // Using hierarchical paths to access internal signals
    wire dut_sta;
    wire dut_sto;
    wire dut_i2c_reset;

    assign dut_sta = dut.sta;
    assign dut_sto = dut.sto;
    assign dut_i2c_reset = dut.i2c_reset;

    // Task to drive I2C lines with timing
    task automatic drive_i2c(input scl_val, input sda_val, input sda_oe_val);
        begin
            scl_drv = scl_val;
            sda_drv = sda_val;
            sda_oe = sda_oe_val;
            #1; // Allow signals to settle
        end
    endtask

    // Task to create a start condition (SDA falling while SCL high)
    task automatic gen_start_condition();
        begin
            // Initial state: SCL high, SDA high
            drive_i2c(1'b1, 1'b1, 1'b1);
            #5;
            // SDA falling while SCL high
            drive_i2c(1'b1, 1'b0, 1'b1);
            #5;
        end
    endtask

    // Task to create a stop condition (SDA rising while SCL high)
    task automatic gen_stop_condition();
        begin
            // Initial state: SCL high, SDA low
            drive_i2c(1'b1, 1'b0, 1'b1);
            #5;
            // SDA rising while SCL high
            drive_i2c(1'b1, 1'b1, 1'b1);
            #5;
        end
    endtask

    // Task to check internal signals
    task automatic check_signals(
        input string scenario,
        input logic expected_sta,
        input logic expected_sto,
        input logic expected_i2c_reset
    );
        begin
            #2; // Wait for DUT to process
            if (dut_sta !== expected_sta) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: sta expected %b, got %b",
                       scenario, expected_sta, dut_sta);
            end
            if (dut_sto !== expected_sto) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: sto expected %b, got %b",
                       scenario, expected_sto, dut_sto);
            end
            if (dut_i2c_reset !== expected_i2c_reset) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] %s: i2c_reset expected %b, got %b",
                       scenario, expected_i2c_reset, dut_i2c_reset);
            end
        end
    endtask

    // Task to release SDA (let DUT drive it)
    task automatic release_sda();
        begin
            sda_oe = 1'b0;
            #1;
        end
    endtask

    // Task to drive SDA
    task automatic drive_sda(input logic val);
        begin
            sda_oe = 1'b1;
            sda_drv = val;
            #1;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        scl_drv = 1'b1;
        sda_drv = 1'b1;
        sda_oe = 1'b1;
        #10;

        // ============================================
        // Test 1: start_detected
        // Verify that a start condition sets sta and clears sto
        // ============================================
        $display("Test 1: start_detected");
        // First, ensure we're in a known state with a stop condition
        gen_stop_condition();
        check_signals("after_stop_before_start", 1'b0, 1'b1, 1'b1);
        
        // Now generate a start condition
        gen_start_condition();
        check_signals("start_detected", 1'b1, 1'b0, 1'b1);

        // ============================================
        // Test 2: stop_detected
        // Verify that a stop condition sets sto and clears sta
        // ============================================
        $display("Test 2: stop_detected");
        // Generate a stop condition from the current state
        gen_stop_condition();
        check_signals("stop_detected", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 3: low_clock_data_zero
        // Verify that SDA changes while SCL is low do NOT trigger start/stop
        // ============================================
        $display("Test 3: low_clock_data_zero");
        // First, set up a known state with a stop condition
        gen_stop_condition();
        check_signals("before_low_clock_data_zero", 1'b0, 1'b1, 1'b1);
        
        // Drive SCL low
        drive_i2c(1'b0, 1'b1, 1'b1);
        #5;
        // Change SDA to 0 while SCL is low - should NOT trigger start
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        check_signals("low_clock_data_zero", 1'b0, 1'b1, 1'b1);
        
        // Change SDA back to 1 while SCL is low - should NOT trigger stop
        drive_i2c(1'b0, 1'b1, 1'b1);
        #5;
        check_signals("low_clock_data_one", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 4: low_clock_data_one
        // Additional verification that SDA changes while SCL low don't affect sta/sto
        // ============================================
        $display("Test 4: low_clock_data_one");
        // Already tested above, but let's do a more explicit test
        // Drive SCL low, then toggle SDA multiple times
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        check_signals("low_clock_data_one_a", 1'b0, 1'b1, 1'b1);
        
        drive_i2c(1'b0, 1'b1, 1'b1);
        #5;
        check_signals("low_clock_data_one_b", 1'b0, 1'b1, 1'b1);
        
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        check_signals("low_clock_data_one_c", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 5: Verify i2c_reset assertion on both start and stop
        // ============================================
        $display("Test 5: i2c_reset on start and stop");
        // Generate start condition
        gen_start_condition();
        check_signals("i2c_reset_on_start", 1'b1, 1'b0, 1'b1);
        
        // Generate stop condition
        gen_stop_condition();
        check_signals("i2c_reset_on_stop", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 6: Verify that start clears sto and stop clears sta
        // ============================================
        $display("Test 6: start clears sto, stop clears sta");
        // Generate stop to set sto
        gen_stop_condition();
        check_signals("stop_sets_sto", 1'b0, 1'b1, 1'b1);
        
        // Generate start - should clear sto and set sta
        gen_start_condition();
        check_signals("start_clears_sto", 1'b1, 1'b0, 1'b1);
        
        // Generate stop - should clear sta and set sto
        gen_stop_condition();
        check_signals("stop_clears_sta", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 7: Edge case - SDA changes exactly at SCL edge
        // Verify that SDA falling while SCL is high is detected as start
        // even if SCL falls shortly after
        // ============================================
        $display("Test 7: SDA falling at SCL high edge");
        // Set SCL high, SDA high
        drive_i2c(1'b1, 1'b1, 1'b1);
        #5;
        // SDA falls while SCL is high
        drive_i2c(1'b1, 1'b0, 1'b1);
        #2;
        check_signals("sda_fall_scl_high", 1'b1, 1'b0, 1'b1);
        // Now SCL falls
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        // sta should remain set
        check_signals("scl_fall_after_start", 1'b1, 1'b0, 1'b1);

        // ============================================
        // Test 8: Multiple start/stop sequences
        // ============================================
        $display("Test 8: Multiple start/stop sequences");
        for (int i = 0; i < 3; i++) begin
            gen_start_condition();
            check_signals($sformatf("multi_start_%0d", i), 1'b1, 1'b0, 1'b1);
            gen_stop_condition();
            check_signals($sformatf("multi_stop_%0d", i), 1'b0, 1'b1, 1'b1);
        end

        // ============================================
        // Test 9: Verify that SDA rising while SCL low does NOT trigger stop
        // ============================================
        $display("Test 9: SDA rising while SCL low - no stop");
        // Set SCL low, SDA low
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        // SDA rises while SCL is low
        drive_i2c(1'b0, 1'b1, 1'b1);
        #5;
        check_signals("sda_rise_scl_low", 1'b0, 1'b1, 1'b1);

        // ============================================
        // Test 10: Verify that SDA falling while SCL low does NOT trigger start
        // ============================================
        $display("Test 10: SDA falling while SCL low - no start");
        // Set SCL low, SDA high
        drive_i2c(1'b0, 1'b1, 1'b1);
        #5;
        // SDA falls while SCL is low
        drive_i2c(1'b0, 1'b0, 1'b1);
        #5;
        check_signals("sda_fall_scl_low", 1'b0, 1'b1, 1'b1);

        // All tests passed
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end

endmodule
