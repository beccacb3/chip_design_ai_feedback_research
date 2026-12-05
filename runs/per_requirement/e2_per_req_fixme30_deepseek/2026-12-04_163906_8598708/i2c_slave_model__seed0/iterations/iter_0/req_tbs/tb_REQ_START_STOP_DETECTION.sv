`timescale 1ns/1ps

module tb_REQ_START_STOP_DETECTION;
    // DUT signals
    reg scl;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Internal signals for monitoring
    reg sta, sto, i2c_reset;
    
    // Monitor DUT internal signals
    always @* begin
        sta = dut.sta;
        sto = dut.sto;
        i2c_reset = dut.i2c_reset;
    end
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            // Release SDA (pull-up)
            force dut.sda = 1'b1;
            #10;
            release dut.sda;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task generate_start;
        begin
            // SDA high, SCL high
            force dut.sda = 1'b1;
            #5;
            // SDA falls while SCL high
            force dut.sda = 1'b0;
            #5;
            release dut.sda;
            #5;
        end
    endtask
    
    // Task to generate stop condition
    task generate_stop;
        begin
            // SDA low, SCL high
            force dut.sda = 1'b0;
            #5;
            // SDA rises while SCL high
            force dut.sda = 1'b1;
            #5;
            release dut.sda;
            #5;
        end
    endtask
    
    // Task to check start detection
    task check_start_detected;
        input [31:0] test_id;
        begin
            #1; // Allow propagation
            if (dut.sta !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Start condition not detected (sta=%b)", test_id, dut.sta);
            end
            if (dut.sto !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: sto not cleared after start (sto=%b)", test_id, dut.sto);
            end
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: i2c_reset not asserted after start", test_id);
            end
        end
    endtask
    
    // Task to check stop detection
    task check_stop_detected;
        input [31:0] test_id;
        begin
            #1; // Allow propagation
            if (dut.sto !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Stop condition not detected (sto=%b)", test_id, dut.sto);
            end
            if (dut.sta !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: sta not cleared after stop (sta=%b)", test_id, dut.sta);
            end
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: i2c_reset not asserted after stop", test_id);
            end
        end
    endtask
    
    // Task to check no false detection
    task check_no_detection;
        input [31:0] test_id;
        input [1:0] expected_sta;
        input [1:0] expected_sto;
        begin
            #1; // Allow propagation
            if (dut.sta !== expected_sta) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Unexpected sta value (sta=%b, expected=%b)", test_id, dut.sta, expected_sta);
            end
            if (dut.sto !== expected_sto) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Unexpected sto value (sto=%b, expected=%b)", test_id, dut.sto, expected_sto);
            end
        end
    endtask
    
    // Task to reset DUT state
    task reset_dut;
        begin
            // Force SDA high and SCL high, then generate start to reset
            force dut.sda = 1'b1;
            scl = 1;
            #10;
            // Generate start to reset state
            force dut.sda = 1'b0;
            #5;
            release dut.sda;
            #5;
            // Generate stop to clear
            force dut.sda = 1'b0;
            #5;
            force dut.sda = 1'b1;
            #5;
            release dut.sda;
            #10;
        end
    endtask
    
    // Test 1: Start detection
    task test_start_detected;
        begin
            $display("  Test: start_detected");
            reset_dut();
            generate_start();
            check_start_detected(1);
        end
    endtask
    
    // Test 2: Stop detection
    task test_stop_detected;
        begin
            $display("  Test: stop_detected");
            reset_dut();
            // First generate start
            generate_start();
            #5;
            // Then generate stop
            generate_stop();
            check_stop_detected(2);
        end
    endtask
    
    // Test 3: SDA low while SCL low (no start/stop)
    task test_low_clock_data_zero;
        begin
            $display("  Test: low_clock_data_zero");
            reset_dut();
            // SCL low, SDA low - should not detect start or stop
            scl = 0;
            force dut.sda = 1'b0;
            #10;
            check_no_detection(3, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 4: SDA high while SCL low (no start/stop)
    task test_low_clock_data_one;
        begin
            $display("  Test: low_clock_data_one");
            reset_dut();
            // SCL low, SDA high - should not detect start or stop
            scl = 0;
            force dut.sda = 1'b1;
            #10;
            check_no_detection(4, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 5: SDA transitions while SCL low (no detection)
    task test_transition_low_clock;
        begin
            $display("  Test: transition_low_clock");
            reset_dut();
            // SCL low, SDA transitions - should not detect start or stop
            scl = 0;
            force dut.sda = 1'b1;
            #5;
            force dut.sda = 1'b0;
            #5;
            check_no_detection(5, 1'b0, 1'b0);
            force dut.sda = 1'b1;
            #5;
            check_no_detection(5, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 6: Start then stop sequence
    task test_start_stop_sequence;
        begin
            $display("  Test: start_stop_sequence");
            reset_dut();
            generate_start();
            check_start_detected(6);
            #5;
            generate_stop();
            check_stop_detected(6);
        end
    endtask
    
    // Test 7: Stop then start sequence
    task test_stop_start_sequence;
        begin
            $display("  Test: stop_start_sequence");
            reset_dut();
            // Generate start first
            generate_start();
            #5;
            // Generate stop
            generate_stop();
            check_stop_detected(7);
            #5;
            // Generate start again
            generate_start();
            check_start_detected(7);
        end
    endtask
    
    // Test 8: Repeated start (start while already in start state)
    task test_repeated_start;
        begin
            $display("  Test: repeated_start");
            reset_dut();
            generate_start();
            check_start_detected(8);
            #5;
            // Generate another start
            generate_start();
            check_start_detected(8);
        end
    endtask
    
    // Test 9: SDA stable high with SCL high (no detection)
    task test_stable_high;
        begin
            $display("  Test: stable_high");
            reset_dut();
            // Both high, stable
            scl = 1;
            force dut.sda = 1'b1;
            #20;
            check_no_detection(9, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 10: SDA stable low with SCL high (no detection)
    task test_stable_low;
        begin
            $display("  Test: stable_low");
            reset_dut();
            // SCL high, SDA low stable
            scl = 1;
            force dut.sda = 1'b0;
            #20;
            check_no_detection(10, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 11: Start detection clears previous stop
    task test_start_clears_stop;
        begin
            $display("  Test: start_clears_stop");
            reset_dut();
            // Generate start
            generate_start();
            #5;
            // Generate stop
            generate_stop();
            check_stop_detected(11);
            #5;
            // Generate start - should clear sto
            generate_start();
            check_start_detected(11);
            if (dut.sto !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 11: sto not cleared by start");
            end
        end
    endtask
    
    // Test 12: Stop detection clears previous start
    task test_stop_clears_start;
        begin
            $display("  Test: stop_clears_start");
            reset_dut();
            // Generate start
            generate_start();
            check_start_detected(12);
            #5;
            // Generate stop - should clear sta
            generate_stop();
            check_stop_detected(12);
            if (dut.sta !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 12: sta not cleared by stop");
            end
        end
    endtask
    
    // Test 13: i2c_reset assertion on start
    task test_reset_on_start;
        begin
            $display("  Test: reset_on_start");
            reset_dut();
            generate_start();
            #1;
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 13: i2c_reset not asserted on start");
            end
        end
    endtask
    
    // Test 14: i2c_reset assertion on stop
    task test_reset_on_stop;
        begin
            $display("  Test: reset_on_stop");
            reset_dut();
            generate_start();
            #5;
            generate_stop();
            #1;
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 14: i2c_reset not asserted on stop");
            end
        end
    endtask
    
    // Test 15: i2c_reset deassertion after start/stop
    task test_reset_deassertion;
        begin
            $display("  Test: reset_deassertion");
            reset_dut();
            generate_start();
            #10;
            if (dut.i2c_reset !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 15: i2c_reset not deasserted after start");
            end
            generate_stop();
            #10;
            if (dut.i2c_reset !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 15: i2c_reset not deasserted after stop");
            end
        end
    endtask
    
    // Test 16: No detection when SDA changes while SCL low
    task test_no_detection_scl_low;
        begin
            $display("  Test: no_detection_scl_low");
            reset_dut();
            // SCL low, SDA changes
            scl = 0;
            force dut.sda = 1'b1;
            #5;
            force dut.sda = 1'b0;
            #5;
            check_no_detection(16, 1'b0, 1'b0);
            force dut.sda = 1'b1;
            #5;
            check_no_detection(16, 1'b0, 1'b0);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 17: Start detection with SCL high and SDA falling edge
    task test_start_falling_edge;
        begin
            $display("  Test: start_falling_edge");
            reset_dut();
            // SCL high, SDA falling
            scl = 1;
            force dut.sda = 1'b1;
            #5;
            force dut.sda = 1'b0;
            #5;
            check_start_detected(17);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 18: Stop detection with SCL high and SDA rising edge
    task test_stop_rising_edge;
        begin
            $display("  Test: stop_rising_edge");
            reset_dut();
            // First generate start
            generate_start();
            #5;
            // SCL high, SDA rising
            scl = 1;
            force dut.sda = 1'b0;
            #5;
            force dut.sda = 1'b1;
            #5;
            check_stop_detected(18);
            release dut.sda;
            #5;
        end
    endtask
    
    // Test 19: Start detection resets state machine
    task test_start_resets_state;
        begin
            $display("  Test: start_resets_state");
            reset_dut();
            // Put DUT in some state
            generate_start();
            #5;
            // Force some state
            dut.state = 3'b100; // data state
            #1;
            // Generate start
            generate_start();
            #1;
            if (dut.state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 19: State not reset to idle after start (state=%b)", dut.state);
            end
        end
    endtask
    
    // Test 20: Stop detection resets state machine
    task test_stop_resets_state;
        begin
            $display("  Test: stop_resets_state");
            reset_dut();
            // Put DUT in some state
            generate_start();
            #5;
            // Force some state
            dut.state = 3'b100; // data state
            #1;
            // Generate stop
            generate_stop();
            #1;
            if (dut.state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 20: State not reset to idle after stop (state=%b)", dut.state);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_START_STOP_DETECTION tests");
        
        // Initialize
        init_bus();
        
        // Run all tests
        test_start_detected();
        test_stop_detected();
        test_low_clock_data_zero();
        test_low_clock_data_one();
        test_transition_low_clock();
        test_start_stop_sequence();
        test_stop_start_sequence();
        test_repeated_start();
        test_stable_high();
        test_stable_low();
        test_start_clears_stop();
        test_stop_clears_start();
        test_reset_on_start();
        test_reset_on_stop();
        test_reset_deassertion();
        test_no_detection_scl_low();
        test_start_falling_edge();
        test_stop_rising_edge();
        test_start_resets_state();
        test_stop_resets_state();
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout");
    end

endmodule
