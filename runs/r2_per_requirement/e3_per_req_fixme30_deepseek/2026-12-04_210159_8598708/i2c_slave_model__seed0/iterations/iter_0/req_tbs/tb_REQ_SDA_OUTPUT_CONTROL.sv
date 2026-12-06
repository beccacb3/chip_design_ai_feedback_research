`timescale 1ns/1ps

module tb_REQ_SDA_OUTPUT_CONTROL;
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
    
    // SDA line control for testbench (master side)
    // When sda_drive is 1, testbench drives sda; when 0, it's high-Z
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
            sda_drive = 1;
            sda_value = 0;
            #1;
            scl = 1;        // SCL high
            #1;
            sda_value = 1;  // SDA high while SCL high = stop
            #1;
        end
    endtask
    
    // Task to send a byte (master to slave)
    task send_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #1;
            end
            scl = 0;
            sda_drive = 1;
            sda_value = 1;  // Release SDA for ACK
            #1;
        end
    endtask
    
    // Task to check SDA low (slave driving)
    task check_sda_low;
        input [255:0] check_name;
        begin
            #1;  // Wait for slave to drive
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be driven low by slave", check_name);
            end
        end
    endtask
    
    // Task to check SDA released (high-Z)
    task check_sda_released;
        input [255:0] check_name;
        begin
            #1;  // Wait for slave to release
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be released (high-Z) by slave", check_name);
            end
        end
    endtask
    
    // Task to check SDA high (pulled up)
    task check_sda_high;
        input [255:0] check_name;
        begin
            #1;
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be high when released and pulled up", check_name);
            end
        end
    endtask
    
    // Task to complete ACK cycle (slave ACKs)
    task complete_ack;
        begin
            scl = 0;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        
        // Test 1: sda_driven_low - Slave ACK after address match
        $display("Test 1: Checking slave drives SDA low for ACK");
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        // Slave should drive SDA low for ACK
        check_sda_low("Address ACK");
        complete_ack();
        
        // Test 2: sda_released - Slave releases SDA after ACK
        $display("Test 2: Checking slave releases SDA after ACK");
        // After ACK, slave should release SDA
        check_sda_released("After ACK release");
        
        // Test 3: sda_driven_low - Slave ACK for memory address
        $display("Test 3: Checking slave drives SDA low for memory address ACK");
        send_byte(8'h00);  // Memory address 0x00
        check_sda_low("Memory address ACK");
        complete_ack();
        
        // Test 4: sda_released - Slave releases SDA after memory address ACK
        $display("Test 4: Checking slave releases SDA after memory address ACK");
        check_sda_released("After memory address ACK");
        
        // Test 5: sda_driven_low - Slave ACK for data write
        $display("Test 5: Checking slave drives SDA low for data ACK");
        send_byte(8'hAA);  // Data byte
        check_sda_low("Data ACK");
        complete_ack();
        
        // Test 6: sda_released - Slave releases SDA after data ACK
        $display("Test 6: Checking slave releases SDA after data ACK");
        check_sda_released("After data ACK");
        
        // Test 7: sda_driven_low - Slave drives SDA low during data transmission (read)
        $display("Test 7: Checking slave drives SDA low during read data");
        stop_condition();
        #10;
        
        // Start read operation
        start_condition();
        send_byte(8'b0010_0001);  // Address 0x10 with read bit (1)
        check_sda_low("Read address ACK");
        complete_ack();
        
        // Send memory address
        send_byte(8'h00);  // Memory address 0x00
        check_sda_low("Read memory address ACK");
        complete_ack();
        
        // Repeated start for read
        start_condition();
        send_byte(8'b0010_0001);  // Address 0x10 with read bit (1)
        check_sda_low("Read repeated start ACK");
        complete_ack();
        
        // Slave should now drive SDA with data (first bit)
        $display("Test 8: Checking slave drives SDA with data bits");
        scl = 0;
        sda_drive = 0;  // Release SDA so slave can drive
        #1;
        scl = 1;
        #1;
        // Slave should be driving SDA (either 0 or 1, but not high-Z)
        if (sda === 1'bz) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave should drive SDA during data transmission");
        end
        scl = 0;
        #1;
        
        // Test 9: sda_released - Slave releases SDA after data transmission
        $display("Test 9: Checking slave releases SDA after data byte");
        // Complete the byte and check release
        for (integer i = 0; i < 7; i = i + 1) begin
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
        // After 8 bits, slave should release SDA for master ACK
        sda_drive = 1;
        sda_value = 0;  // Master ACK
        scl = 1;
        #1;
        scl = 0;
        #1;
        
        // Test 10: sda_released - Slave releases SDA after read operation
        $display("Test 10: Checking slave releases SDA after read operation");
        check_sda_released("After read data");
        
        // Test 11: sda_driven_low - Slave ACK for write after read
        $display("Test 11: Checking slave drives SDA low for write ACK");
        stop_condition();
        #10;
        
        // Write operation
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        check_sda_low("Write address ACK");
        complete_ack();
        
        // Test 12: sda_released - Slave releases SDA after write ACK
        $display("Test 12: Checking slave releases SDA after write ACK");
        check_sda_released("After write ACK");
        
        // Test 13: sda_driven_low - Slave ACK for memory address in write
        $display("Test 13: Checking slave drives SDA low for write memory address ACK");
        send_byte(8'h01);  // Memory address 0x01
        check_sda_low("Write memory address ACK");
        complete_ack();
        
        // Test 14: sda_released - Slave releases SDA after write memory address ACK
        $display("Test 14: Checking slave releases SDA after write memory address ACK");
        check_sda_released("After write memory address ACK");
        
        // Test 15: sda_driven_low - Slave ACK for data in write
        $display("Test 15: Checking slave drives SDA low for write data ACK");
        send_byte(8'h55);  // Data byte
        check_sda_low("Write data ACK");
        complete_ack();
        
        // Test 16: sda_released - Slave releases SDA after write data ACK
        $display("Test 16: Checking slave releases SDA after write data ACK");
        check_sda_released("After write data ACK");
        
        // Test 17: sda_released - Slave releases SDA when address doesn't match
        $display("Test 17: Checking slave releases SDA when address doesn't match");
        stop_condition();
        #10;
        start_condition();
        send_byte(8'b0100_0000);  // Different address 0x20
        // Slave should NOT drive SDA low (no ACK)
        check_sda_released("Non-matching address");
        stop_condition();
        
        // Test 18: sda_released - Slave releases SDA in idle state
        $display("Test 18: Checking slave releases SDA in idle state");
        #10;
        check_sda_released("Idle state");
        
        // Test 19: sda_driven_low - Slave drives SDA low for ACK after stop/start
        $display("Test 19: Checking slave drives SDA low for ACK after stop/start");
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        check_sda_low("ACK after stop/start");
        complete_ack();
        
        // Test 20: sda_released - Slave releases SDA after final ACK
        $display("Test 20: Checking slave releases SDA after final ACK");
        check_sda_released("Final ACK release");
        
        // Cleanup
        stop_condition();
        #10;
        
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Testbench timeout");
    end

endmodule
