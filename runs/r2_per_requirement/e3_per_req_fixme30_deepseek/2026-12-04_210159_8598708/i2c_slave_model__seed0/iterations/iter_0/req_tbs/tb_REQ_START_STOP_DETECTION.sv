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
    
    // Pull-up on sda
    pullup(sda);
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task start_condition;
        begin
            // SDA high, SCL high
            force dut.sda_o = 1;
            #10;
            // SDA falling while SCL high
            force dut.sda_o = 0;
            #10;
            release dut.sda_o;
            #10;
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition;
        begin
            // SDA low, SCL high
            force dut.sda_o = 0;
            #10;
            // SDA rising while SCL high
            force dut.sda_o = 1;
            #10;
            release dut.sda_o;
            #10;
        end
    endtask
    
    // Task to generate SDA change while SCL low (data bit)
    task data_bit_low_clock;
        input bit value;
        begin
            // SCL low
            scl = 0;
            #10;
            // Change SDA while SCL low
            force dut.sda_o = value;
            #10;
            release dut.sda_o;
            #10;
            // SCL high
            scl = 1;
            #10;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize
        init_bus;
        
        // Test 1: Start detection
        start_condition;
        #10;
        if (dut.sta !== 1'b1) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected (sta not set)");
        if (dut.sto !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition did not clear sto");
        if (dut.i2c_reset !== 1'b1) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted on start");
        $display("  start_detected: PASS");
        
        // Test 2: Stop detection
        stop_condition;
        #10;
        if (dut.sto !== 1'b1) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected (sto not set)");
        if (dut.sta !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition did not clear sta");
        if (dut.i2c_reset !== 1'b1) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted on stop");
        $display("  stop_detected: PASS");
        
        // Test 3: SDA change while SCL low (data bit 0) - should not trigger start/stop
        // Reset state first
        force dut.sta = 0;
        force dut.sto = 0;
        release dut.sta;
        release dut.sto;
        #10;
        
        data_bit_low_clock(0);
        #10;
        if (dut.sta !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] SDA low while SCL low incorrectly detected as start");
        if (dut.sto !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] SDA low while SCL low incorrectly detected as stop");
        if (dut.i2c_reset !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset asserted for data bit while SCL low");
        $display("  low_clock_data_zero: PASS");
        
        // Test 4: SDA change while SCL low (data bit 1) - should not trigger start/stop
        data_bit_low_clock(1);
        #10;
        if (dut.sta !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] SDA high while SCL low incorrectly detected as start");
        if (dut.sto !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] SDA high while SCL low incorrectly detected as stop");
        if (dut.i2c_reset !== 1'b0) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset asserted for data bit while SCL low");
        $display("  low_clock_data_one: PASS");
        
        // Final check: verify start clears sto and stop clears sta
        // Start after stop
        start_condition;
        #10;
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0) 
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start after stop not properly detected");
        
        stop_condition;
        #10;
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0) 
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop after start not properly detected");
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end
    
    // Monitor for unexpected failures
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Test timeout");
    end

endmodule
