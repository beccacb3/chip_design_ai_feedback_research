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
    reg sta_reg, sto_reg;
    wire i2c_reset;
    
    // Monitor DUT internal signals
    assign i2c_reset = dut.i2c_reset;
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            force dut.sda = 1'b1;
            #20;
            release dut.sda;
            #20;
        end
    endtask
    
    // Task to generate start condition
    task generate_start;
        begin
            // Ensure bus is idle (SDA high, SCL high)
            force dut.sda = 1'b1;
            scl = 1;
            #10;
            // SDA falls while SCL high
            force dut.sda = 1'b0;
            #10;
            // SCL falls
            scl = 0;
            #10;
            release dut.sda;
            #20; // Allow DUT to process
        end
    endtask
    
    // Task to generate stop condition
    task generate_stop;
        begin
            // Ensure SDA low, SCL low
            force dut.sda = 1'b0;
            scl = 0;
            #10;
            // SCL rises
            scl = 1;
            #10;
            // SDA rises while SCL high
            force dut.sda = 1'b1;
            #10;
            release dut.sda;
            #20; // Allow DUT to process
        end
    endtask
    
    // Task to generate clock pulse with data
    task clock_pulse(input bit data);
        begin
            // Set data while SCL low
            force dut.sda = data;
            #10;
            // SCL rises
            scl = 1;
            #10;
            // SCL falls
            scl = 0;
            #10;
            release dut.sda;
            #10;
        end
    endtask
    
    // Task to check start detection
    task check_start_detected;
        begin
            #1; // Allow propagation
            if (dut.sta !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - sta not set");
            end
            if (dut.sto !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - sto not cleared");
            end
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - i2c_reset not asserted");
            end
        end
    endtask
    
    // Task to check stop detection
    task check_stop_detected;
        begin
            #1; // Allow propagation
            if (dut.sto !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - sto not set");
            end
            if (dut.sta !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - sta not cleared");
            end
            if (dut.i2c_reset !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - i2c_reset not asserted");
            end
        end
    endtask
    
    // Task to check no detection
    task check_no_detection;
        begin
            #1; // Allow propagation
            if (dut.sta !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected start detection");
            end
            if (dut.sto !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected stop detection");
            end
            if (dut.i2c_reset !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected i2c_reset assertion");
            end
        end
    endtask
    
    // Task to reset DUT state after detection
    task reset_dut_state;
        begin
            // Generate a stop to clear start state, or start to clear stop state
            if (dut.sta) begin
                generate_stop();
                #20;
            end
            if (dut.sto) begin
                generate_start();
                #20;
            end
            // Ensure bus is idle
            init_bus();
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        #20;
        
        // Test 1: start_detected
        $display("Test: start_detected");
        generate_start();
        check_start_detected();
        #20;
        reset_dut_state();
        
        // Test 2: stop_detected
        $display("Test: stop_detected");
        generate_stop();
        check_stop_detected();
        #20;
        reset_dut_state();
        
        // Test 3: low_clock_data_zero
        $display("Test: low_clock_data_zero");
        // Ensure SCL is low
        scl = 0;
        #10;
        // Drive SDA low while SCL low - should not trigger detection
        force dut.sda = 1'b0;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Test 4: low_clock_data_one
        $display("Test: low_clock_data_one");
        // Ensure SCL is low
        scl = 0;
        #10;
        // Drive SDA high while SCL low - should not trigger detection
        force dut.sda = 1'b1;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Additional edge case: SDA transitions while SCL low
        $display("Test: transition while SCL low");
        scl = 0;
        #10;
        // Transition SDA from high to low while SCL low
        force dut.sda = 1'b1;
        #10;
        force dut.sda = 1'b0;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Test start after stop detection
        $display("Test: start after stop");
        // Ensure bus is idle first
        init_bus();
        generate_start();
        check_start_detected();
        #20;
        reset_dut_state();
        
        // Test stop after start detection
        $display("Test: stop after start");
        // Ensure bus is idle first
        init_bus();
        generate_stop();
        check_stop_detected();
        #20;
        reset_dut_state();
        
        // Final cleanup
        init_bus();
        #20;
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout");
    end

endmodule
