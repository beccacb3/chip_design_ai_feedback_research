`timescale 1ns/1ps

module tb_REQ_RESET_ON_START_STOP;
    // DUT signals
    reg scl;
    wire sda;
    reg sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA pull-up (default high)
    pullup(sda);
    
    // Tri-state driver for SDA - only drive when sda_drive is 0 or 1
    // When sda_drive is 2'bz, release the bus
    assign sda = (sda_drive === 1'b0) ? 1'b0 : 
                 (sda_drive === 1'b1) ? 1'b1 : 1'bz;
    
    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl;
    end
    
    // Task to generate I2C start condition
    task i2c_start;
        begin
            // Ensure SDA is high first
            sda_drive = 1'b1;
            @(negedge scl);
            #1;
            // Start condition: SDA goes low while SCL is high
            sda_drive = 1'b0;
            #1;
            // Wait for SCL to go low before releasing
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to generate I2C stop condition
    task i2c_stop;
        begin
            // Ensure SDA is low first
            sda_drive = 1'b0;
            @(negedge scl);
            #1;
            // Stop condition: SDA goes high while SCL is high
            sda_drive = 1'b1;
            #1;
            // Wait for SCL to go low before releasing
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to send a byte on I2C bus
    task i2c_send_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                sda_drive = data[i];
                #1;
            end
            // Release SDA for ACK
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to check reset behavior after start condition
    task check_start_reset;
        begin
            // Send start condition
            i2c_start();
            
            // Wait for DUT to process start and release SDA
            #20;
            
            // Check that SDA is released (high due to pullup)
            // The DUT should have set sda_o to 1, releasing the bus
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after start condition");
            end
            
            // Verify DUT is ready for new transaction by sending address
            i2c_start(); // New start
            #5;
            i2c_send_byte({7'b001_0000, 1'b0}); // Write operation
            #20;
            
            // Check if DUT ACKs (SDA low during ACK period)
            // Sample during ACK period (9th clock)
            @(negedge scl);
            #1;
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT did not ACK address after start reset");
            end
            
            // Clean up
            i2c_stop();
            #20;
        end
    endtask
    
    // Task to check reset behavior after stop condition
    task check_stop_reset;
        begin
            // First send a start to get out of idle
            i2c_start();
            #20;
            
            // Send some data to move FSM out of idle
            i2c_send_byte(8'h00);
            #20;
            
            // Send stop condition
            i2c_stop();
            #20;
            
            // After stop, SDA should be released (high due to pullup)
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after stop condition");
            end
            
            // Verify DUT is ready for new transaction by sending start
            i2c_start();
            #5;
            
            // Send address and check for ACK
            i2c_send_byte({7'b001_0000, 1'b0}); // Write operation
            #20;
            
            // Check if DUT ACKs (SDA low during ACK period)
            @(negedge scl);
            #1;
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT did not ACK address after stop reset");
            end
            
            // Clean up
            i2c_stop();
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize SDA
        sda_drive = 1'bz;
        #20;
        
        // Test 1: Start condition reset
        $display("Testing start condition reset...");
        check_start_reset();
        
        // Test 2: Stop condition reset
        $display("Testing stop condition reset...");
        check_stop_reset();
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Test timeout");
    end

endmodule
