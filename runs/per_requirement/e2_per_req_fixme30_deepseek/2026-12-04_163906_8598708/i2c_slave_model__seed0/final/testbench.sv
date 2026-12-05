`timescale 1ns/1ps

// ===== Requirement Group: REQ_START_STOP_DETECTION =====
module tb_REQ_START_STOP_DETECTION;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    reg sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Tri-state SDA driver
    assign sda = sda_drive ? 1'b0 : 1'bz;
    
    // Pull-up resistor
    pullup(sda);
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            sda_drive = 0; // Release SDA (pull-up)
            #50;
        end
    endtask
    
    // Task to generate start condition
    task generate_start;
        begin
            // Ensure SCL is high
            scl = 1;
            #10;
            // SDA high
            sda_drive = 0;
            #10;
            // SDA falls while SCL high
            sda_drive = 1;
            #10;
            // Hold SDA low
            #20;
        end
    endtask
    
    // Task to generate stop condition
    task generate_stop;
        begin
            // Ensure SCL is high
            scl = 1;
            #10;
            // SDA low
            sda_drive = 1;
            #10;
            // SDA rises while SCL high
            sda_drive = 0;
            #10;
            // Hold SDA high
            #20;
        end
    endtask
    
    // Task to reset DUT state
    task reset_dut;
        begin
            // Force SDA high and SCL high
            sda_drive = 0;
            scl = 1;
            #50;
            // Generate start to reset state
            generate_start();
            #50;
            // Generate stop to clear
            generate_stop();
            #50;
            // Wait for DUT to settle
            #50;
        end
    endtask
    
    // Task to check start detection
    task check_start_detected;
        input [31:0] test_id;
        begin
            #20; // Allow propagation
            if (dut.sta !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Start condition not detected (sta=%b)", test_id, dut.sta); end
            end
            if (dut.sto !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: sto not cleared after start (sto=%b)", test_id, dut.sto); end
            end
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: i2c_reset not asserted after start", test_id); end
            end
        end
    endtask
    
    // Task to check stop detection
    task check_stop_detected;
        input [31:0] test_id;
        begin
            #20; // Allow propagation
            if (dut.sto !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Stop condition not detected (sto=%b)", test_id, dut.sto); end
            end
            if (dut.sta !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: sta not cleared after stop (sta=%b)", test_id, dut.sta); end
            end
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: i2c_reset not asserted after stop", test_id); end
            end
        end
    endtask
    
    // Task to check no false detection
    task check_no_detection;
        input [31:0] test_id;
        input [1:0] expected_sta;
        input [1:0] expected_sto;
        begin
            #20; // Allow propagation
            if (dut.sta !== expected_sta) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Unexpected sta value (sta=%b, expected=%b)", test_id, dut.sta, expected_sta); end
            end
            if (dut.sto !== expected_sto) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test %0d: Unexpected sto value (sto=%b, expected=%b)", test_id, dut.sto, expected_sto); end
            end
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
            #50;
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
            sda_drive = 1;
            #50;
            check_no_detection(3, 1'b0, 1'b0);
            sda_drive = 0;
            #10;
        end
    endtask
    
    // Test 4: SDA high while SCL low (no start/stop)
    task test_low_clock_data_one;
        begin
            $display("  Test: low_clock_data_one");
            reset_dut();
            // SCL low, SDA high - should not detect start or stop
            scl = 0;
            sda_drive = 0;
            #50;
            check_no_detection(4, 1'b0, 1'b0);
            #10;
        end
    endtask
    
    // Test 5: SDA transitions while SCL low (no detection)
    task test_transition_low_clock;
        begin
            $display("  Test: transition_low_clock");
            reset_dut();
            // SCL low, SDA transitions - should not detect start or stop
            scl = 0;
            sda_drive = 0;
            #20;
            sda_drive = 1;
            #20;
            check_no_detection(5, 1'b0, 1'b0);
            sda_drive = 0;
            #20;
            check_no_detection(5, 1'b0, 1'b0);
            #10;
        end
    endtask
    
    // Test 6: Start then stop sequence
    task test_start_stop_sequence;
        begin
            $display("  Test: start_stop_sequence");
            reset_dut();
            generate_start();
            check_start_detected(6);
            #50;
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
            #50;
            // Generate stop
            generate_stop();
            check_stop_detected(7);
            #50;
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
            #50;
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
            sda_drive = 0;
            #50;
            check_no_detection(9, 1'b0, 1'b0);
            #10;
        end
    endtask
    
    // Test 10: SDA stable low with SCL high (no detection)
    task test_stable_low;
        begin
            $display("  Test: stable_low");
            reset_dut();
            // SCL high, SDA low stable
            scl = 1;
            sda_drive = 1;
            #50;
            check_no_detection(10, 1'b0, 1'b0);
            sda_drive = 0;
            #10;
        end
    endtask
    
    // Test 11: Start detection clears previous stop
    task test_start_clears_stop;
        begin
            $display("  Test: start_clears_stop");
            reset_dut();
            // Generate start
            generate_start();
            #50;
            // Generate stop
            generate_stop();
            check_stop_detected(11);
            #50;
            // Generate start - should clear sto
            generate_start();
            check_start_detected(11);
            if (dut.sto !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 11: sto not cleared by start"); end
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
            #50;
            // Generate stop - should clear sta
            generate_stop();
            check_stop_detected(12);
            if (dut.sta !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 12: sta not cleared by stop"); end
            end
        end
    endtask
    
    // Test 13: i2c_reset assertion on start
    task test_reset_on_start;
        begin
            $display("  Test: reset_on_start");
            reset_dut();
            generate_start();
            #20;
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 13: i2c_reset not asserted on start"); end
            end
        end
    endtask
    
    // Test 14: i2c_reset assertion on stop
    task test_reset_on_stop;
        begin
            $display("  Test: reset_on_stop");
            reset_dut();
            generate_start();
            #50;
            generate_stop();
            #20;
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 14: i2c_reset not asserted on stop"); end
            end
        end
    endtask
    
    // Test 15: i2c_reset deassertion after start/stop
    task test_reset_deassertion;
        begin
            $display("  Test: reset_deassertion");
            reset_dut();
            generate_start();
            #50;
            if (dut.i2c_reset !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 15: i2c_reset not deasserted after start"); end
            end
            generate_stop();
            #50;
            if (dut.i2c_reset !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 15: i2c_reset not deasserted after stop"); end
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
            sda_drive = 0;
            #20;
            sda_drive = 1;
            #20;
            check_no_detection(16, 1'b0, 1'b0);
            sda_drive = 0;
            #20;
            check_no_detection(16, 1'b0, 1'b0);
            #10;
        end
    endtask
    
    // Test 17: Start detection with SCL high and SDA falling edge
    task test_start_falling_edge;
        begin
            $display("  Test: start_falling_edge");
            reset_dut();
            // SCL high, SDA falling
            scl = 1;
            sda_drive = 0;
            #20;
            sda_drive = 1;
            #20;
            check_start_detected(17);
            sda_drive = 0;
            #10;
        end
    endtask
    
    // Test 18: Stop detection with SCL high and SDA rising edge
    task test_stop_rising_edge;
        begin
            $display("  Test: stop_rising_edge");
            reset_dut();
            // First generate start
            generate_start();
            #50;
            // SCL high, SDA rising
            scl = 1;
            sda_drive = 1;
            #20;
            sda_drive = 0;
            #20;
            check_stop_detected(18);
            #10;
        end
    endtask
    
    // Test 19: Start detection resets state machine
    task test_start_resets_state;
        begin
            $display("  Test: start_resets_state");
            reset_dut();
            // Put DUT in some state
            generate_start();
            #50;
            // Force some state
            dut.state = 3'b100; // data state
            #20;
            // Generate start
            generate_start();
            #20;
            if (dut.state !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 19: State not reset to idle after start (state=%b)", dut.state); end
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
            #50;
            // Force some state
            dut.state = 3'b100; // data state
            #20;
            // Generate stop
            generate_stop();
            #20;
            if (dut.state !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test 20: State not reset to idle after stop (state=%b)", dut.state); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA pull-up (default high)
    pullup(sda);
    
    // Task to initialize bus to idle state
    task init_bus;
        begin
            scl = 1;
            // Wait for SDA to settle high via pullup
            #50;
            // Ensure DUT has processed idle state
            #50;
        end
    endtask
    
    // Task to generate start condition
    task start_condition;
        begin
            // SDA high, SCL high (idle)
            #10;
            // SDA goes low while SCL high
            force sda = 0;
            #10;
            // SCL goes low
            scl = 0;
            #10;
            release sda;
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition;
        begin
            // SDA low, SCL low
            #10;
            // SCL goes high
            scl = 1;
            #10;
            // SDA goes high while SCL high
            force sda = 1;
            #10;
            release sda;
        end
    endtask
    
    // Task to check reset behavior after start/stop
    task check_reset_behavior;
        input string condition_name;
        reg ld_sampled;
        begin
            // Wait for DUT to process the condition and update sequential logic
            #30;
            
            // Check that FSM is reset to idle (state = 0)
            if (dut.state !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: FSM not reset to idle, state = %0d", condition_name, dut.state); end
            end
            
            // Check that sda_o is set to 1 (released)
            if (dut.sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: sda_o not set to 1, sda_o = %0d", condition_name, dut.sda_o); end
            end
            
            // Check that bit counter load signal is asserted
            // ld is a pulse, so sample it during the condition window
            // We need to check that ld was asserted at some point
            // Since we can't easily detect a pulse after the fact, 
            // we check that the bit counter gets loaded on the next clock edge
            // First, verify ld is asserted (it should still be high if we sample early enough)
            // But since we waited 30ns, ld may have already deasserted
            // Instead, check that bit_cnt is 0 after a clock edge
            // Apply a clock edge to allow bit_cnt to load
            scl = 0;
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
            
            // Now check bit_cnt is 0 (loaded from ld assertion)
            if (dut.bit_cnt !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: bit_cnt not reset, bit_cnt = %0d", condition_name, dut.bit_cnt); end
            end
            
            // Check that ld was asserted by verifying bit_cnt loaded correctly
            // If ld was not asserted, bit_cnt would not have been loaded
            // We can also check the internal ld signal if it's still high
            // But it's a pulse, so we'll rely on bit_cnt check
        end
    endtask
    
    // Task to check ld assertion during start/stop
    task check_ld_assertion;
        input string condition_name;
        begin
            // Sample ld immediately after the condition
            #5;
            if (dut.ld !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: ld not asserted, ld = %0d", condition_name, dut.ld); end
            end
        end
    endtask
    
    // Test 1: Start condition reset
    task test_start_reset;
        begin
            $display("Testing start condition reset...");
            init_bus;
            start_condition;
            check_ld_assertion("start_reset");
            check_reset_behavior("start_reset");
            $display("Start condition reset test passed");
        end
    endtask
    
    // Test 2: Stop condition reset
    task test_stop_reset;
        begin
            $display("Testing stop condition reset...");
            init_bus;
            // First create a start condition to get out of idle
            start_condition;
            #30;
            // Then create a stop condition
            stop_condition;
            check_ld_assertion("stop_reset");
            check_reset_behavior("stop_reset");
            $display("Stop condition reset test passed");
        end
    endtask
    
    // Test 3: Reset after partial transaction (start, then stop)
    task test_partial_transaction_reset;
        begin
            $display("Testing reset after partial transaction...");
            init_bus;
            start_condition;
            #30;
            // Send some bits (partial address)
            force sda = 0;
            #10;
            scl = 0;
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
            release sda;
            #10;
            // Now stop condition
            stop_condition;
            check_ld_assertion("partial_transaction_stop");
            check_reset_behavior("partial_transaction_stop");
            $display("Partial transaction reset test passed");
        end
    endtask
    
    // Test 4: Multiple start/stop cycles
    task test_multiple_cycles;
        begin
            integer i;
            $display("Testing multiple start/stop cycles...");
            for (i = 0; i < 3; i++) begin
                init_bus;
                start_condition;
                check_ld_assertion($sformatf("start_cycle_%0d", i));
                check_reset_behavior($sformatf("start_cycle_%0d", i));
                #30;
                stop_condition;
                check_ld_assertion($sformatf("stop_cycle_%0d", i));
                check_reset_behavior($sformatf("stop_cycle_%0d", i));
                #30;
            end
            $display("Multiple start/stop cycles test passed");
        end
    endtask
    
    // Test 5: Reset during data transfer
    task test_reset_during_data;
        begin
            $display("Testing reset during data transfer...");
            init_bus;
            start_condition;
            #30;
            // Simulate being in data state by sending address and data
            // Send address byte (0x20 = 0010_0000, write)
            force sda = 0; // bit 7
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 6
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 1; // bit 5
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 4
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 3
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 2
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 1
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 0 (write)
            #10; scl = 1; #10; scl = 0; #10;
            release sda;
            #30;
            // Now stop condition during data transfer
            stop_condition;
            check_ld_assertion("reset_during_data");
            check_reset_behavior("reset_during_data");
            $display("Reset during data transfer test passed");
        end
    endtask
    
    // Test 6: Verify SDA line is released after reset
    task test_sda_release;
        begin
            $display("Testing SDA line release after reset...");
            init_bus;
            start_condition;
            #30;
            // Force SDA low to simulate slave driving
            force sda = 0;
            #10;
            // Stop condition
            stop_condition;
            #30;
            // Check that SDA is released (high due to pullup)
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after stop, sda = %0d", sda); end
            end
            $display("SDA line release test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RESET_ON_START_STOP tests...");
        
        // Run all tests
        test_start_reset;
        #50;
        test_stop_reset;
        #50;
        test_partial_transaction_reset;
        #50;
        test_multiple_cycles;
        #50;
        test_reset_during_data;
        #50;
        test_sda_release;
        #50;
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ADDRESS_RECOGNITION =====
module tb_REQ_ADDRESS_RECOGNITION;
    reg __req_done = 1'b0;
    // DUT signals
    logic scl = 1'b1;
    logic sda_drive = 1'b1;
    wire sda;
    
    // Pull-up resistor model for I2C bus
    pullup(sda);
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line with pull-up
    assign sda = sda_drive;
    
    // I2C timing parameters
    localparam T_HALF = 5;
    localparam T_SETTLE = 10;  // Additional settle time for SDA
    
    // Task: generate start condition
    task start_condition();
        sda_drive = 1'b1;
        #T_HALF;
        scl = 1'b1;
        #T_HALF;
        sda_drive = 1'b0;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
    endtask
    
    // Task: generate stop condition
    task stop_condition();
        sda_drive = 1'b0;
        #T_HALF;
        scl = 1'b1;
        #T_HALF;
        sda_drive = 1'b1;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
    endtask
    
    // Task: send one byte (MSB first)
    task send_byte(input [7:0] data);
        for (int i = 7; i >= 0; i--) begin
            sda_drive = data[i];
            #T_HALF;
            scl = 1'b1;
            #T_HALF;
            scl = 1'b0;
            #T_HALF;
        end
    endtask
    
    // Task: check ACK (expect sda low after 9th clock)
    task check_ack(input string scenario);
        sda_drive = 1'bz;  // Release SDA for slave to drive
        #T_SETTLE;         // Allow slave to drive SDA low
        scl = 1'b1;
        #1;                // Small delay to avoid race
        if (sda !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s: Expected ACK (SDA low), got SDA=%b", scenario, sda); end
        end
        scl = 1'b0;
        #T_HALF;
        sda_drive = 1'b1;
        #T_SETTLE;  // Ensure SDA returns high
    endtask
    
    // Task: check NACK (expect sda high after 9th clock)
    task check_nack(input string scenario);
        sda_drive = 1'bz;  // Release SDA for slave to drive
        #T_SETTLE;         // Allow SDA to settle high via pull-up
        scl = 1'b1;
        #1;                // Small delay to avoid race
        if (sda !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s: Expected NACK (SDA high), got SDA=%b", scenario, sda); end
        end
        scl = 1'b0;
        #T_HALF;
        sda_drive = 1'b1;
        #T_SETTLE;  // Ensure SDA returns high
    endtask
    
    // Task: send address byte and check response
    task test_address(input [7:0] addr_byte, input bit expect_ack, input string scenario);
        start_condition();
        send_byte(addr_byte);
        if (expect_ack)
            check_ack(scenario);
        else
            check_nack(scenario);
        stop_condition();
        #T_SETTLE;  // Ensure bus is idle before next test
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'b1;
        scl = 1'b1;
        #100;
        
        // Test 1: Address match with write operation (R/W=0)
        // Address = 0x10 (7'b001_0000), R/W=0 -> byte = 0x20
        test_address(8'h20, 1'b1, "address_match_write");
        
        // Test 2: Address match with read operation (R/W=1)
        // Address = 0x10 (7'b001_0000), R/W=1 -> byte = 0x21
        test_address(8'h21, 1'b1, "address_match_read");
        
        // Test 3: Address mismatch
        // Address = 0x11 (7'b001_0001), R/W=0 -> byte = 0x22
        test_address(8'h22, 1'b0, "address_mismatch");
        
        // Test 4: Another mismatch with different address
        // Address = 0x00, R/W=1 -> byte = 0x01
        test_address(8'h01, 1'b0, "address_mismatch_zero");
        
        // Test 5: Boundary address match (0x10 with R/W=0)
        test_address(8'h20, 1'b1, "address_match_boundary");
        
        // Test 6: Address match with all ones in address (0x7F)
        // Address = 0x7F, R/W=0 -> byte = 0xFE
        test_address(8'hFE, 1'b0, "address_mismatch_max");
        
        // Test 7: Address match with all zeros in address (0x00)
        // Address = 0x00, R/W=0 -> byte = 0x00
        test_address(8'h00, 1'b0, "address_mismatch_zero_addr");
        
        // Test 8: Verify address match with R/W=1 again
        test_address(8'h21, 1'b1, "address_match_read_again");
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_PRELOAD =====
module tb_REQ_READ_DATA_PRELOAD;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    wire sda_bus = sda_enable ? sda_drive : 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda_bus)
    );
    
    // Internal signals for monitoring
    reg [7:0] mem_expected [0:3];
    
    // Tasks
    task init_bus;
        begin
            scl = 1'b1;
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            #10;
        end
    endtask
    
    task start_condition;
        begin
            // Ensure bus is idle
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            scl = 1'b1;
            #5;
            // Start condition: SDA falls while SCL is high
            sda_drive = 1'b0;
            #5;  // Hold SCL high after SDA falls
            scl = 1'b0;
            #2;
        end
    endtask
    
    task stop_condition;
        begin
            // Ensure SDA is low
            sda_drive = 1'b0;
            sda_enable = 1'b1;
            #2;
            // Stop condition: SDA rises while SCL is high
            scl = 1'b1;
            #5;
            sda_drive = 1'b1;
            #5;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                sda_enable = 1'b1;
                #2;  // Setup time
                scl = 1'b1;
                #5;  // Clock high time
                scl = 1'b0;
                #2;  // Clock low time
            end
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            sda_enable = 1'b1;
            #2;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #2;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            #2;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #2;
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer i;
        reg [7:0] temp;
        begin
            temp = 8'h00;
            sda_enable = 1'b0; // Release SDA for slave to drive
            for (i = 7; i >= 0; i = i - 1) begin
                #2;
                scl = 1'b1;
                #5;
                temp[i] = sda_bus;
                scl = 1'b0;
                #2;
            end
            data = temp;
        end
    endtask
    
    task check_ack;
        begin
            sda_enable = 1'b0; // Release SDA
            #2;
            scl = 1'b1;
            #5;
            if (sda_bus !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK from slave"); end
            end
            scl = 1'b0;
            #2;
        end
    endtask
    
    task write_mem(input [7:0] mem_addr, input [7:0] data);
        begin
            // Start condition
            start_condition;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            check_ack;
            // Send memory address
            send_byte(mem_addr);
            check_ack;
            // Send data
            send_byte(data);
            check_ack;
            // Stop condition
            stop_condition;
            #10;
        end
    endtask
    
    task read_mem(input [7:0] mem_addr, output [7:0] data);
        reg [7:0] read_data;
        begin
            // Start condition
            start_condition;
            // Send address with write bit (to set memory address)
            send_byte({7'b001_0000, 1'b0});
            check_ack;
            // Send memory address
            send_byte(mem_addr);
            check_ack;
            // Repeated start
            start_condition;
            // Send address with read bit
            send_byte({7'b001_0000, 1'b1});
            check_ack;
            // Read data
            read_byte(read_data);
            send_nack;
            // Stop condition
            stop_condition;
            data = read_data;
            #10;
        end
    endtask
    
    // Test sequence
    initial begin
        integer i;
        reg [7:0] read_data;
        
        // Initialize
        init_bus;
        
        // Initialize memory with known values
        for (i = 0; i < 4; i = i + 1) begin
            mem_expected[i] = 8'hA0 + i;
        end
        
        // Write test data to memory
        write_mem(8'h00, mem_expected[0]);
        write_mem(8'h01, mem_expected[1]);
        write_mem(8'h02, mem_expected[2]);
        write_mem(8'h03, mem_expected[3]);
        
        // Test read preload for each memory location
        for (i = 0; i < 4; i = i + 1) begin
            read_mem(8'h00 + i, read_data);
            if (read_data !== mem_expected[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at address %0d: expected %h, got %h", i, mem_expected[i], read_data); end
            end
        end
        
        // Test corner case: read from address 0x03 (last memory location)
        read_mem(8'h03, read_data);
        if (read_data !== mem_expected[3]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at last address: expected %h, got %h", mem_expected[3], read_data); end
        end
        
        // Test corner case: read from address 0x00 (first memory location)
        read_mem(8'h00, read_data);
        if (read_data !== mem_expected[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at first address: expected %h, got %h", mem_expected[0], read_data); end
        end
        
        // Test corner case: read after write to same address
        write_mem(8'h02, 8'h5A);
        mem_expected[2] = 8'h5A;
        read_mem(8'h02, read_data);
        if (read_data !== mem_expected[2]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch after write: expected %h, got %h", mem_expected[2], read_data); end
        end
        
        // Test corner case: read multiple times from same address
        read_mem(8'h01, read_data);
        if (read_data !== mem_expected[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First read mismatch at address 1: expected %h, got %h", mem_expected[1], read_data); end
        end
        read_mem(8'h01, read_data);
        if (read_data !== mem_expected[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second read mismatch at address 1: expected %h, got %h", mem_expected[1], read_data); end
        end
        
        // Test corner case: read with different data values
        write_mem(8'h00, 8'h00);
        mem_expected[0] = 8'h00;
        read_mem(8'h00, read_data);
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read zero data mismatch: expected 00, got %h", read_data); end
        end
        
        write_mem(8'h00, 8'hFF);
        mem_expected[0] = 8'hFF;
        read_mem(8'h00, read_data);
        if (read_data !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read max data mismatch: expected FF, got %h", read_data); end
        end
        
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_MEMORY_ADDRESS_RECEPTION =====
module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'b1;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'bz : 1'b0;
    
    // Testbench control
    logic ack_received;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    localparam ACK_SETTLE = 15;  // Increased settle time for DUT internal delays
    
    // Tasks
    task send_start;
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_stop;
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task check_ack;
        begin
            sda_drive = 1'b1;  // Release SDA
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(ACK_SETTLE);  // Wait for DUT to process and drive ACK after falling edge
            ack_received = (sda === 1'b0);
            #(HALF_PERIOD);
        end
    endtask
    
    task send_addr_write(input [6:0] addr);
        begin
            send_byte({addr, 1'b0});
            check_ack;
            if (!ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged"); end
            end
        end
    endtask
    
    task send_mem_addr(input [7:0] addr);
        begin
            send_byte(addr);
            check_ack;
        end
    endtask
    
    // Test scenarios
    task test_implemented_memory_address;
        begin
            $display("Testing implemented memory address (0-15)");
            send_start;
            send_addr_write(7'b001_0000);
            
            // Test address 0
            send_mem_addr(8'h00);
            if (!ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x00 should be acknowledged"); end
            end
            
            // Test address 15
            send_mem_addr(8'h0F);
            if (!ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x0F should be acknowledged"); end
            end
            
            send_stop;
        end
    endtask
    
    task test_acknowledged_out_of_range_address;
        begin
            $display("Testing acknowledged out-of-range address (16-255)");
            send_start;
            send_addr_write(7'b001_0000);
            
            // Test address 16 (first out-of-range)
            send_mem_addr(8'h10);
            if (!ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x10 should be acknowledged (spec says 0-15 valid, but implementation acknowledges all)"); end
            end
            
            // Test address 255
            send_mem_addr(8'hFF);
            if (!ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0xFF should be acknowledged (spec says 0-15 valid, but implementation acknowledges all)"); end
            end
            
            send_stop;
        end
    endtask
    
    task test_rejected_address;
        begin
            $display("Testing rejected address (non-matching device address)");
            send_start;
            
            // Send wrong device address
            send_byte(8'b001_0001_0);  // address 0x08 with write bit
            check_ack;
            if (ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Non-matching address should not be acknowledged"); end
            end
            
            send_stop;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        scl = 1;
        sda_drive = 1'b1;
        #(BIT_PERIOD);
        
        // Run tests
        test_implemented_memory_address;
        test_acknowledged_out_of_range_address;
        test_rejected_address;
        
        // All tests passed
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_GMA_ACK_STATE =====
module tb_REQ_GMA_ACK_STATE;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    reg sda_drive;
    reg sda_enable;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA tri-state control
    assign sda = sda_enable ? sda_drive : 1'bz;
    
    // Testbench variables
    reg [7:0] read_data;
    reg [7:0] expected_data;
    integer i;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam SETTLE_TIME = 10;  // Increased settle time for state transitions
    localparam STATE_TRANSITION_TIME = 20;  // Time for gma_ack to data transition
    
    // Task: Initialize bus
    task init_bus;
        begin
            scl = 1'b1;
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task: Generate start condition
    task start_cond;
        begin
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Generate stop condition
    task stop_cond;
        begin
            scl = 1'b0;
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Send byte (master to slave)
    task send_byte;
        input [7:0] data;
        integer bit_idx;
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive = data[bit_idx];
                #HALF_PERIOD;
                scl = 1'b1;
                #HALF_PERIOD;
                scl = 1'b0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Read ACK from slave
    task read_ack;
        output ack;
        begin
            sda_enable = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            ack = sda;
            scl = 1'b0;
            #HALF_PERIOD;
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Read byte from slave
    task read_byte;
        output [7:0] data;
        integer bit_idx;
        begin
            sda_enable = 1'b0;
            data = 8'b0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #HALF_PERIOD;
                scl = 1'b1;
                #HALF_PERIOD;
                data[bit_idx] = sda;
                scl = 1'b0;
                #HALF_PERIOD;
            end
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Send ACK from master
    task send_ack;
        begin
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Send NACK from master
    task send_nack;
        begin
            sda_drive = 1'b1;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Write operation (address + mem_addr + data)
    task write_operation;
        input [7:0] mem_addr;
        input [7:0] write_data;
        reg ack;
        begin
            // Send start
            start_cond;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged"); end
            // Send memory address
            send_byte(mem_addr);
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged"); end
            // Wait for gma_ack state transition to complete
            #STATE_TRANSITION_TIME;
            // Send data
            send_byte(write_data);
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged"); end
            // Stop
            stop_cond;
        end
    endtask
    
    // Task: Read operation (address + mem_addr + read data)
    task read_operation;
        input [7:0] mem_addr;
        output [7:0] read_data;
        reg ack;
        begin
            // Send start
            start_cond;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged"); end
            // Send memory address
            send_byte(mem_addr);
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged"); end
            // Wait for gma_ack state transition to complete
            #STATE_TRANSITION_TIME;
            // Send repeated start
            start_cond;
            // Send address with read bit
            send_byte({7'b001_0000, 1'b1});
            read_ack(ack);
            if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read address not acknowledged"); end
            // Read data
            read_byte(read_data);
            send_nack;
            // Stop
            stop_cond;
        end
    endtask
    
    // Test: Verify gma_ack state transition
    task test_gma_ack_state;
        reg ack;
        reg [7:0] test_data;
        begin
            // Test 1: Write operation - verify transition after gma_ack
            $display("Test 1: Write operation - checking gma_ack transition");
            write_operation(8'h00, 8'hA5);
            
            // Test 2: Read operation - verify transition after gma_ack
            $display("Test 2: Read operation - checking gma_ack transition");
            read_operation(8'h00, test_data);
            if (test_data !== 8'hA5) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch after gma_ack transition"); end
            
            // Test 3: Multiple write operations to verify consistent behavior
            $display("Test 3: Multiple write operations");
            write_operation(8'h01, 8'h5A);
            write_operation(8'h02, 8'hFF);
            write_operation(8'h03, 8'h00);
            
            // Test 4: Read back all written data
            $display("Test 4: Read back all data");
            read_operation(8'h01, test_data);
            if (test_data !== 8'h5A) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x01"); end
            read_operation(8'h02, test_data);
            if (test_data !== 8'hFF) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x02"); end
            read_operation(8'h03, test_data);
            if (test_data !== 8'h00) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x03"); end
            
            // Test 5: Verify transition with different memory addresses
            $display("Test 5: Different memory addresses");
            write_operation(8'h10, 8'h12);
            read_operation(8'h10, test_data);
            if (test_data !== 8'h12) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x10"); end
            
            // Test 6: Verify transition with boundary addresses
            $display("Test 6: Boundary addresses");
            write_operation(8'h00, 8'h01);
            write_operation(8'hFF, 8'h02);
            read_operation(8'h00, test_data);
            if (test_data !== 8'h01) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x00"); end
            read_operation(8'hFF, test_data);
            if (test_data !== 8'h02) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0xFF"); end
            
            // Test 7: Verify transition with all data patterns
            $display("Test 7: All data patterns");
            write_operation(8'h20, 8'h00);
            write_operation(8'h21, 8'hFF);
            write_operation(8'h22, 8'h55);
            write_operation(8'h23, 8'hAA);
            read_operation(8'h20, test_data);
            if (test_data !== 8'h00) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x20"); end
            read_operation(8'h21, test_data);
            if (test_data !== 8'hFF) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x21"); end
            read_operation(8'h22, test_data);
            if (test_data !== 8'h55) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x22"); end
            read_operation(8'h23, test_data);
            if (test_data !== 8'hAA) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x23"); end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize
        init_bus;
        
        // Run tests
        test_gma_ack_state;
        
        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DATA_STORAGE =====
module tb_REQ_WRITE_DATA_STORAGE;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    assign sda = sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench constants
    localparam I2C_ADDR = 7'b001_0000;
    localparam WRITE = 1'b0;
    localparam READ = 1'b1;
    
    // Testbench variables
    logic [7:0] mem_addr;
    logic [7:0] data_byte;
    logic [7:0] expected_mem [0:3];
    logic [7:0] read_data;
    logic [7:0] captured_data;
    int error_count = 0;
    
    // Initialize expected memory
    initial begin
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = 8'h00;
        end
    end
    
    // Task: Generate I2C start condition
    task i2c_start();
        sda_drive = 1'b1;
        #5;
        scl = 1'b1;
        #5;
        sda_drive = 1'b0;
        #5;
        scl = 1'b0;
        #5;
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop();
        sda_drive = 1'b0;
        #5;
        scl = 1'b1;
        #5;
        sda_drive = 1'b1;
        #5;
    endtask
    
    // Task: Send a byte and check ACK
    task send_byte(input [7:0] byte_data, output logic ack);
        int i;
        // Send MSB first
        for (i = 7; i >= 0; i--) begin
            sda_drive = byte_data[i];
            #5;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #5;
        end
        // Release SDA for ACK
        sda_drive = 1'bz;
        #5;
        scl = 1'b1;
        #5;
        // Sample ACK after settling delay
        #1;
        ack = (sda === 1'b0);
        scl = 1'b0;
        #5;
    endtask
    
    // Task: Read a byte from slave
    task read_byte(output [7:0] byte_data, input logic send_ack);
        int i;
        byte_data = 8'h00;
        sda_drive = 1'bz;
        for (i = 7; i >= 0; i--) begin
            #5;
            scl = 1'b1;
            #5;
            // Sample after settling delay
            #1;
            byte_data[i] = sda;
            scl = 1'b0;
            #5;
        end
        // Send ACK or NACK
        if (send_ack) begin
            sda_drive = 1'b0;
        end else begin
            sda_drive = 1'b1;
        end
        #5;
        scl = 1'b1;
        #5;
        scl = 1'b0;
        #5;
        sda_drive = 1'bz;
    endtask
    
    // Task: Write data to slave memory
    task write_memory(input [7:0] addr, input [7:0] data);
        logic ack;
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in write operation"); end
        end
        // Send memory address
        send_byte(addr, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address"); end
        end
        // Send data byte
        send_byte(data, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte"); end
        end
        // Stop condition
        i2c_stop();
        // Update expected memory
        expected_mem[addr] = data;
    endtask
    
    // Task: Read data from slave memory
    // Note: The DUT increments memory address after each write.
    // To read from a specific address, we need to write to addr-1 first,
    // then perform a read which will read from the incremented address.
    task read_memory(input [7:0] addr, output [7:0] data);
        logic ack;
        logic [7:0] setup_addr;
        
        // If addr is 0, we need to write to 0x03 (wraps around)
        if (addr == 8'h00) begin
            setup_addr = 8'h03;
        end else begin
            setup_addr = addr - 1;
        end
        
        // Start condition
        i2c_start();
        // Send address + write bit to set memory address
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in read setup"); end
        end
        // Send memory address (addr-1 so that after increment, it points to addr)
        send_byte(setup_addr, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in read setup"); end
        end
        // Repeated start
        i2c_start();
        // Send address + read bit
        send_byte({I2C_ADDR, READ}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in read operation"); end
        end
        // Read data byte
        read_byte(data, 1'b0); // NACK to end read
        // Stop condition
        i2c_stop();
    endtask
    
    // Test 1: Write data to memory and verify storage
    task test_write_data_complete();
        logic [7:0] read_back;
        logic ack;
        
        $display("Test 1: Write data to memory and verify storage");
        
        // Write to address 0
        write_memory(8'h00, 8'hA5);
        
        // Read back and verify
        read_memory(8'h00, read_back);
        if (read_back !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x00. Expected 0xA5, got 0x%02h", read_back); end
        end
        
        // Write to address 1
        write_memory(8'h01, 8'h3C);
        
        // Read back and verify
        read_memory(8'h01, read_back);
        if (read_back !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x01. Expected 0x3C, got 0x%02h", read_back); end
        end
        
        // Write to address 2
        write_memory(8'h02, 8'hFF);
        
        // Read back and verify
        read_memory(8'h02, read_back);
        if (read_back !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x02. Expected 0xFF, got 0x%02h", read_back); end
        end
        
        // Write to address 3
        write_memory(8'h03, 8'h00);
        
        // Read back and verify
        read_memory(8'h03, read_back);
        if (read_back !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x03. Expected 0x00, got 0x%02h", read_back); end
        end
        
        $display("Test 1 passed");
    endtask
    
    // Test 2: Write multiple bytes sequentially (address increment)
    task test_write_data_in_progress();
        logic [7:0] read_back;
        logic ack;
        
        $display("Test 2: Write multiple bytes sequentially");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in sequential write"); end
        end
        // Send memory address 0x00
        send_byte(8'h00, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in sequential write"); end
        end
        // Send data bytes sequentially
        send_byte(8'h11, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 0 in sequential write"); end
        end
        expected_mem[0] = 8'h11;
        
        send_byte(8'h22, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 1 in sequential write"); end
        end
        expected_mem[1] = 8'h22;
        
        send_byte(8'h33, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 2 in sequential write"); end
        end
        expected_mem[2] = 8'h33;
        
        send_byte(8'h44, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 3 in sequential write"); end
        end
        expected_mem[3] = 8'h44;
        
        // Stop condition
        i2c_stop();
        
        // Verify all data
        read_memory(8'h00, read_back);
        if (read_back !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x00. Expected 0x11, got 0x%02h", read_back); end
        end
        
        read_memory(8'h01, read_back);
        if (read_back !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x01. Expected 0x22, got 0x%02h", read_back); end
        end
        
        read_memory(8'h02, read_back);
        if (read_back !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x02. Expected 0x33, got 0x%02h", read_back); end
        end
        
        read_memory(8'h03, read_back);
        if (read_back !== 8'h44) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x03. Expected 0x44, got 0x%02h", read_back); end
        end
        
        $display("Test 2 passed");
    endtask
    
    // Test 3: Write data and verify ACK behavior
    task test_write_ack_behavior();
        logic ack;
        logic [7:0] read_back;
        
        $display("Test 3: Write data and verify ACK behavior");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in ACK test"); end
        end
        // Send memory address
        send_byte(8'h01, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in ACK test"); end
        end
        // Send data byte
        send_byte(8'h5A, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte in ACK test"); end
        end
        // Stop condition
        i2c_stop();
        
        // Update expected memory
        expected_mem[1] = 8'h5A;
        
        // Read back and verify
        read_memory(8'h01, read_back);
        if (read_back !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch after ACK test. Expected 0x5A, got 0x%02h", read_back); end
        end
        
        $display("Test 3 passed");
    endtask
    
    // Test 4: Write data to all addresses and verify
    task test_write_all_addresses();
        logic [7:0] read_back;
        logic [7:0] test_data [0:3];
        
        $display("Test 4: Write data to all addresses");
        
        // Test data
        test_data[0] = 8'hDE;
        test_data[1] = 8'hAD;
        test_data[2] = 8'hBE;
        test_data[3] = 8'hEF;
        
        // Write to all addresses
        for (int i = 0; i < 4; i++) begin
            write_memory(i[7:0], test_data[i]);
        end
        
        // Read back and verify all
        for (int i = 0; i < 4; i++) begin
            read_memory(i[7:0], read_back);
            if (read_back !== test_data[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x%02h. Expected 0x%02h, got 0x%02h", i, test_data[i], read_back); end
            end
        end
        
        $display("Test 4 passed");
    endtask
    
    // Test 5: Write data and verify memory address increment
    task test_address_increment();
        logic ack;
        logic [7:0] read_back;
        
        $display("Test 5: Write data and verify address increment");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in increment test"); end
        end
        // Send memory address 0x02
        send_byte(8'h02, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in increment test"); end
        end
        // Send data byte
        send_byte(8'h77, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte in increment test"); end
        end
        // Send another data byte (should go to address 0x03)
        send_byte(8'h88, ack);
        if (!ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after second data byte in increment test"); end
        end
        // Stop condition
        i2c_stop();
        
        // Update expected memory
        expected_mem[2] = 8'h77;
        expected_mem[3] = 8'h88;
        
        // Verify data
        read_memory(8'h02, read_back);
        if (read_back !== 8'h77) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment mismatch at addr 0x02. Expected 0x77, got 0x%02h", read_back); end
        end
        
        read_memory(8'h03, read_back);
        if (read_back !== 8'h88) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment mismatch at addr 0x03. Expected 0x88, got 0x%02h", read_back); end
        end
        
        $display("Test 5 passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        scl = 1'b1;
        #10;
        
        // Run tests
        test_write_data_complete();
        test_write_data_in_progress();
        test_write_ack_behavior();
        test_write_all_addresses();
        test_address_increment();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl = 1;
    wire sda;
    reg sda_drive = 1'bz;
    assign sda = sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench control
    reg [7:0] mem_data [0:3];
    reg [7:0] read_data;
    reg [7:0] expected_data;
    reg [7:0] mem_addr;
    reg [7:0] received_byte;
    reg [7:0] bit_count;
    reg [7:0] i;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    
    // Tasks
    task init_mem();
        begin
            for (i = 0; i < 4; i = i + 1) begin
                mem_data[i] = 8'hA0 + i;
            end
        end
    endtask
    
    task start_condition();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer j;
        begin
            for (j = 7; j >= 0; j = j - 1) begin
                sda_drive = data[j];
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer j;
        begin
            data = 0;
            sda_drive = 1'bz;
            for (j = 7; j >= 0; j = j - 1) begin
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                data[j] = sda;
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK from slave"); end
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task read_nack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected NACK from slave"); end
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task write_mem(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            read_ack();
            send_byte(addr);
            read_ack();
            send_byte(data);
            read_ack();
            stop_condition();
            mem_data[addr] = data;
        end
    endtask
    
    task read_mem_sequential(input [7:0] start_addr, input integer num_bytes);
        integer k;
        reg [7:0] data;
        begin
            // Set memory address via write command
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            read_ack();
            send_byte(start_addr);
            read_ack();
            stop_condition();
            
            // Read data sequentially
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            read_ack();
            
            for (k = 0; k < num_bytes; k = k + 1) begin
                read_byte(data);
                if (data !== mem_data[start_addr + k]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0x%02h: expected 0x%02h, got 0x%02h", start_addr+k, mem_data[start_addr+k], data); end
                end
                // Check ACK for valid addresses (0-3)
                if ((start_addr + k) < 4) begin
                    read_ack();
                end else begin
                    read_nack();
                end
            end
            stop_condition();
        end
    endtask
    
    // Test scenarios
    task test_read_data_shift();
        begin
            $display("Testing read_data_shift scenario...");
            // Initialize memory
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            
            // Read first byte
            read_mem_sequential(8'h00, 1);
            
            // Read second byte
            read_mem_sequential(8'h01, 1);
        end
    endtask
    
    task test_read_data_complete_valid();
        begin
            $display("Testing read_data_complete_valid scenario...");
            // Write data to all memory locations
            for (i = 0; i < 4; i = i + 1) begin
                write_mem(i, 8'h10 + i);
            end
            
            // Read all bytes sequentially in one transaction
            read_mem_sequential(8'h00, 4);
        end
    endtask
    
    task test_read_data_complete_invalid();
        begin
            $display("Testing read_data_complete_invalid scenario...");
            // Write data to memory
            write_mem(8'h00, 8'hDE);
            write_mem(8'h01, 8'hAD);
            write_mem(8'h02, 8'hBE);
            write_mem(8'h03, 8'hEF);
            
            // Read from valid address and continue past valid range
            read_mem_sequential(8'h00, 5); // Read 5 bytes, 4 valid + 1 invalid
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_mem();
        scl = 0;
        sda_drive = 1'bz;
        #(BIT_PERIOD);
        
        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_ACK_STATE =====
module tb_REQ_DATA_ACK_STATE;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Drive sda
    assign sda = sda_drive;
    
    // Test control
    logic [7:0] read_data;
    logic [7:0] expected_mem [0:3];
    
    // I2C timing
    localparam T_HALF = 10;
    
    // Tasks
    task wait_half_period;
        #T_HALF;
    endtask
    
    task send_start;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    task send_stop;
        begin
            scl = 0;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 1;
            #1;
            sda_drive = 1'b1;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #1;
                scl = 1;
                #1;
                scl = 0;
                #1;
            end
            sda_drive = 1'bz; // Release bus for ACK
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i--) begin
                #1;
                scl = 1;
                #1;
                data[i] = sda;
                scl = 0;
                #1;
            end
        end
    endtask
    
    task check_ack;
        begin
            #1;
            scl = 1;
            #1;
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected ACK from slave"); end
            end
            scl = 0;
            #1;
        end
    endtask
    
    task check_nack;
        begin
            #1;
            scl = 1;
            #1;
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected NACK from slave"); end
            end
            scl = 0;
            #1;
        end
    endtask
    
    // Test scenarios
    task test_read_continue;
        begin
            $display("Testing read_continue scenario...");
            
            // Initialize memory
            expected_mem[0] = 8'hA5;
            expected_mem[1] = 8'h5A;
            expected_mem[2] = 8'hFF;
            expected_mem[3] = 8'h00;
            
            // Write to memory first
            send_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            send_byte(8'hA5); // Data
            check_ack();
            send_byte(8'h5A); // Data
            check_ack();
            send_byte(8'hFF); // Data
            check_ack();
            send_byte(8'h00); // Data
            check_ack();
            send_stop();
            
            // Read operation
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            
            // Read first byte
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data); end
            end
            send_ack(); // Master ACK to continue
            
            // Read second byte
            read_byte(read_data);
            if (read_data !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0x5A, got 0x%02h", read_data); end
            end
            send_ack(); // Master ACK to continue
            
            // Read third byte
            read_byte(read_data);
            if (read_data !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xFF, got 0x%02h", read_data); end
            end
            send_ack(); // Master ACK to continue
            
            // Read fourth byte
            read_byte(read_data);
            if (read_data !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0x00, got 0x%02h", read_data); end
            end
            send_nack(); // Master NACK to stop
            
            send_stop();
            $display("read_continue scenario passed");
        end
    endtask
    
    task test_read_stop;
        begin
            $display("Testing read_stop scenario...");
            
            // Read operation with NACK after first byte
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h00); // Memory address
            check_ack();
            
            // Read first byte
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data); end
            end
            send_nack(); // Master NACK to stop
            
            send_stop();
            $display("read_stop scenario passed");
        end
    endtask
    
    task test_write_continue;
        begin
            $display("Testing write_continue scenario...");
            
            // Write operation
            send_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(8'h01); // Memory address
            check_ack();
            
            // Write multiple bytes
            send_byte(8'h11);
            check_ack();
            send_byte(8'h22);
            check_ack();
            send_byte(8'h33);
            check_ack();
            
            send_stop();
            
            // Verify memory contents
            send_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            send_byte(8'h01); // Memory address
            check_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h11) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x01: expected 0x11, got 0x%02h", read_data); end
            end
            send_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h22) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x02: expected 0x22, got 0x%02h", read_data); end
            end
            send_ack();
            
            read_byte(read_data);
            if (read_data !== 8'h33) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write data mismatch at addr 0x03: expected 0x33, got 0x%02h", read_data); end
            end
            send_nack();
            
            send_stop();
            $display("write_continue scenario passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #10;
        
        // Run test scenarios
        test_read_continue();
        #10;
        test_read_stop();
        #10;
        test_write_continue();
        #10;
        
        $display("PASS: [REQ_DATA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SDA_OUTPUT_CONTROL =====
module tb_REQ_SDA_OUTPUT_CONTROL;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_value;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line control for testbench
    assign sda = sda_drive ? sda_value : 1'bz;
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            sda_drive = 1;
            sda_value = 1;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task start_condition;
        begin
            sda_drive = 1;
            sda_value = 1;
            #1;
            sda_value = 0;  // SDA low while SCL high
            #1;
            scl = 0;        // SCL low after start
            #1;
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition;
        begin
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 0;
            #1;
            scl = 1;        // SCL high
            #1;
            sda_value = 1;  // SDA high while SCL high = stop
            #1;
        end
    endtask
    
    // Task to send a byte (MSB first) and check ACK
    task send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #2;
            end
            // ACK bit - release SDA and check during SCL high
            scl = 0;
            #1;
            sda_drive = 0;  // Release SDA for slave to drive
            #1;
            scl = 1;
            #2;  // Wait for DUT to settle
            ack = (sda === 0);  // ACK is SDA low
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to read a byte from slave
    task read_byte;
        output [7:0] data;
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 0;  // Release SDA for slave to drive
                #1;
                scl = 1;
                #2;
                data[i] = sda;
                #1;
            end
            scl = 0;
            #1;
        end
    endtask
    
    // Task to send ACK from master
    task master_ack;
        begin
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 0;  // ACK = SDA low
            #1;
            scl = 1;
            #2;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to send NACK from master
    task master_nack;
        begin
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;  // NACK = SDA high
            #1;
            scl = 1;
            #2;
            scl = 0;
            #1;
        end
    endtask
    
    // Test 1: Verify SDA released (high-Z) in idle state
    task test_sda_released_idle;
        begin
            $display("  Testing SDA released in idle state");
            init_bus;
            #5;
            
            // In idle state, slave should not drive SDA
            sda_drive = 0;  // Release master drive
            #5;  // Wait for DUT to settle
            if (sda !== 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high-Z in idle state"); end
            end
            
            // Restore bus
            sda_drive = 1;
            sda_value = 1;
            #5;
        end
    endtask
    
    // Test 2: Verify SDA driven low during ACK
    task test_sda_driven_low_ack;
        reg ack;
        begin
            $display("  Testing SDA driven low (ACK)");
            init_bus;
            start_condition;
            
            // Send slave address with write bit (0)
            send_byte(8'h20, ack);  // 0x20 = 001_0000_0
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address"); end
            end
            
            // Verify SDA is driven low during ACK window (while SCL high)
            // The send_byte task already checked ACK, but verify again explicitly
            scl = 0;
            #1;
            sda_drive = 0;  // Release master drive
            #1;
            scl = 1;
            #2;  // Wait for DUT to settle
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK"); end
            end
            scl = 0;
            #1;
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address"); end
            end
            
            // Send data byte
            send_byte(8'hAA, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data"); end
            end
            
            stop_condition;
            #10;
        end
    endtask
    
    // Test 3: Verify SDA released (high-Z) when slave is not driving
    task test_sda_released;
        reg ack;
        reg [7:0] read_data;
        begin
            $display("  Testing SDA released (high-Z)");
            init_bus;
            start_condition;
            
            // Send slave address with read bit (1)
            send_byte(8'h21, ack);  // 0x21 = 001_0000_1
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address for read"); end
            end
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address for read"); end
            end
            
            // Repeated start for read
            start_condition;
            
            // Send slave address with read bit again
            send_byte(8'h21, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address for read (2nd)"); end
            end
            
            // Read data byte - slave should drive SDA
            read_byte(read_data);
            
            // Verify SDA is released (high-Z) after data transmission
            scl = 0;
            #1;
            sda_drive = 0;  // Release master drive
            #5;  // Wait for DUT to settle
            if (sda !== 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-Z) when sda_o is 1"); end
            end
            
            // Send NACK to end read
            master_nack;
            stop_condition;
            #10;
        end
    endtask
    
    // Test 4: Verify SDA driven low during data transmission
    task test_sda_driven_low_data;
        reg ack;
        reg [7:0] read_data;
        begin
            $display("  Testing SDA driven low during data transmission");
            init_bus;
            start_condition;
            
            // Write setup: address + memory address + data
            send_byte(8'h20, ack);  // Write address
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK write address"); end
            end
            
            send_byte(8'h00, ack);  // Memory address
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address"); end
            end
            
            send_byte(8'h55, ack);  // Data
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data"); end
            end
            
            stop_condition;
            #10;
            
            // Now read back to verify data transmission
            init_bus;
            start_condition;
            
            // Read setup: address + memory address + repeated start + read address
            send_byte(8'h20, ack);  // Write address
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK write address (read setup)"); end
            end
            
            send_byte(8'h00, ack);  // Memory address
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address (read setup)"); end
            end
            
            start_condition;
            
            send_byte(8'h21, ack);  // Read address
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK read address"); end
            end
            
            // Read data - slave should drive SDA with data
            read_byte(read_data);
            
            // Verify data
            if (read_data !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0x%02h", read_data); end
            end
            
            // Verify SDA is driven (not high-Z) during data transmission
            // Check during a data bit while SCL is high
            scl = 0;
            #1;
            sda_drive = 0;  // Release master drive
            #1;
            scl = 1;
            #2;  // Wait for DUT to settle
            if (sda === 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA high-Z during data transmission"); end
            end
            
            master_nack;
            stop_condition;
            #10;
        end
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_SDA_OUTPUT_CONTROL tests");
        
        // Test SDA released in idle
        test_sda_released_idle;
        
        // Test SDA driven low (ACK)
        test_sda_driven_low_ack;
        
        // Test SDA released (high-Z)
        test_sda_released;
        
        // Test SDA driven low during data
        test_sda_driven_low_data;
        
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_START_STOP_DETECTION u_REQ_START_STOP_DETECTION();
    tb_REQ_RESET_ON_START_STOP u_REQ_RESET_ON_START_STOP();
    tb_REQ_ADDRESS_RECOGNITION u_REQ_ADDRESS_RECOGNITION();
    tb_REQ_READ_DATA_PRELOAD u_REQ_READ_DATA_PRELOAD();
    tb_REQ_MEMORY_ADDRESS_RECEPTION u_REQ_MEMORY_ADDRESS_RECEPTION();
    tb_REQ_GMA_ACK_STATE u_REQ_GMA_ACK_STATE();
    tb_REQ_WRITE_DATA_STORAGE u_REQ_WRITE_DATA_STORAGE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();
    tb_REQ_DATA_ACK_STATE u_REQ_DATA_ACK_STATE();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_START_STOP_DETECTION.__req_done && u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_MEMORY_ADDRESS_RECEPTION.__req_done && u_REQ_GMA_ACK_STATE.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_ACK_STATE.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
