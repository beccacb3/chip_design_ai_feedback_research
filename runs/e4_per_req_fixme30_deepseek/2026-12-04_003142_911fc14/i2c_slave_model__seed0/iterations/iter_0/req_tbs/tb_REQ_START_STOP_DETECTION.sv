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
            // Drive sda high through pull-up (use weak driver)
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
            // SCL falls
            scl = 0;
            #5;
            release dut.sda;
        end
    endtask
    
    // Task to generate stop condition
    task generate_stop;
        begin
            // SDA low, SCL low
            force dut.sda = 1'b0;
            scl = 0;
            #5;
            // SCL rises
            scl = 1;
            #5;
            // SDA rises while SCL high
            force dut.sda = 1'b1;
            #5;
            release dut.sda;
        end
    endtask
    
    // Task to generate clock pulse with data
    task clock_pulse(input bit data);
        begin
            // Set data while SCL low
            force dut.sda = data;
            #5;
            // SCL rises
            scl = 1;
            #5;
            // SCL falls
            scl = 0;
            #5;
            release dut.sda;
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
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        #10;
        
        // Test 1: start_detected
        $display("Test: start_detected");
        generate_start();
        check_start_detected();
        #10;
        
        // Reset state by generating stop
        generate_stop();
        #10;
        
        // Test 2: stop_detected
        $display("Test: stop_detected");
        generate_stop();
        check_stop_detected();
        #10;
        
        // Reset state by generating start
        generate_start();
        #10;
        
        // Test 3: low_clock_data_zero
        $display("Test: low_clock_data_zero");
        // Ensure SCL is low
        scl = 0;
        #5;
        // Drive SDA low while SCL low - should not trigger detection
        force dut.sda = 1'b0;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Test 4: low_clock_data_one
        $display("Test: low_clock_data_one");
        // Ensure SCL is low
        scl = 0;
        #5;
        // Drive SDA high while SCL low - should not trigger detection
        force dut.sda = 1'b1;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Additional edge case: SDA transitions while SCL low
        $display("Test: transition while SCL low");
        scl = 0;
        #5;
        // Transition SDA from high to low while SCL low
        force dut.sda = 1'b1;
        #5;
        force dut.sda = 1'b0;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Test start after stop detection
        $display("Test: start after stop");
        generate_start();
        check_start_detected();
        #10;
        
        // Test stop after start detection
        $display("Test: stop after start");
        generate_stop();
        check_stop_detected();
        #10;
        
        // Final cleanup
        init_bus();
        #10;
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout");
    end

endmodule
