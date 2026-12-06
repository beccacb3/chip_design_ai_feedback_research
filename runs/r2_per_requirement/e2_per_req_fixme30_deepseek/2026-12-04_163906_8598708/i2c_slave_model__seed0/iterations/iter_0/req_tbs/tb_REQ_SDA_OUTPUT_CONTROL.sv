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
    
    // SDA line control for testbench
    // When sda_drive is 1, testbench drives sda_value
    // When sda_drive is 0, testbench releases sda (high-Z)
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
    
    // Task to send a byte (MSB first)
    // Returns 1 if ACK received (SDA low at ACK position)
    task send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            // Send 8 data bits
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #2;
            end
            // ACK bit - release SDA and check
            scl = 0;
            #1;
            sda_drive = 0;  // Release SDA for slave to drive
            #1;
            scl = 1;
            #2;
            ack = (sda === 0);  // ACK is SDA low
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to read a byte from slave
    // Returns the byte read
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
    
    // Test 1: Verify SDA driven low when sda_o is 0 (ACK)
    task test_sda_driven_low;
        reg ack;
        reg [7:0] read_data;
        begin
            $display("  Testing SDA driven low (ACK)");
            init_bus;
            start_condition;
            
            // Send slave address with write bit (0)
            send_byte(8'h20, ack);  // 0x20 = 001_0000_0
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address");
            end
            
            // Verify SDA is driven low during ACK
            // At this point, slave should be driving SDA low
            scl = 0;
            #1;
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK");
            end
            scl = 1;
            #2;
            scl = 0;
            #1;
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address");
            end
            
            // Send data byte
            send_byte(8'hAA, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data");
            end
            
            stop_condition;
            #10;
        end
    endtask
    
    // Test 2: Verify SDA released (high-Z) when sda_o is 1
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
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address for read");
            end
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address for read");
            end
            
            // Repeated start for read
            start_condition;
            
            // Send slave address with read bit again
            send_byte(8'h21, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address for read (2nd)");
            end
            
            // Read data byte - slave should drive SDA
            read_byte(read_data);
            
            // Verify SDA is released (high-Z) when slave is not driving
            // After read, slave should release SDA
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;  // Master pulls SDA high
            #1;
            scl = 1;
            #2;
            
            // Now check that slave releases SDA (should be high-Z)
            sda_drive = 0;  // Release master drive
            #1;
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-Z) when sda_o is 1");
            end
            
            // Send NACK to end read
            master_nack;
            stop_condition;
            #10;
        end
    endtask
    
    // Test 3: Verify SDA release during idle state
    task test_sda_released_idle;
        begin
            $display("  Testing SDA released in idle state");
            init_bus;
            #5;
            
            // In idle state, slave should not drive SDA
            sda_drive = 0;  // Release master drive
            #1;
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high-Z in idle state");
            end
            
            // Restore bus
            sda_drive = 1;
            sda_value = 1;
            #5;
        end
    endtask
    
    // Test 4: Verify SDA driven low during data transmission
    task test_sda_driven_low_data;
        reg ack;
        reg [7:0] read_data;
        integer i;
        begin
            $display("  Testing SDA driven low during data transmission");
            init_bus;
            start_condition;
            
            // Write setup: address + memory address + data
            send_byte(8'h20, ack);  // Write address
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK write address");
            end
            
            send_byte(8'h00, ack);  // Memory address
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address");
            end
            
            send_byte(8'h55, ack);  // Data
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data");
            end
            
            stop_condition;
            #10;
            
            // Now read back to verify data transmission
            init_bus;
            start_condition;
            
            // Read setup: address + memory address + repeated start + read address
            send_byte(8'h20, ack);  // Write address
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK write address (read setup)");
            end
            
            send_byte(8'h00, ack);  // Memory address
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address (read setup)");
            end
            
            start_condition;
            
            send_byte(8'h21, ack);  // Read address
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK read address");
            end
            
            // Read data - slave should drive SDA with data
            read_byte(read_data);
            
            // Verify data
            if (read_data !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0x%02h", read_data);
            end
            
            // Verify SDA is driven low at some point during data transmission
            // Check that slave drives SDA (not high-Z) during data bits
            scl = 0;
            #1;
            sda_drive = 0;  // Release master drive
            #1;
            scl = 1;
            #2;
            if (sda === 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA high-Z during data transmission");
            end
            
            master_nack;
            stop_condition;
            #10;
        end
    endtest
    
    // Main test flow
    initial begin
        $display("Starting REQ_SDA_OUTPUT_CONTROL tests");
        
        // Test SDA released in idle
        test_sda_released_idle;
        
        // Test SDA driven low (ACK)
        test_sda_driven_low;
        
        // Test SDA released (high-Z)
        test_sda_released;
        
        // Test SDA driven low during data
        test_sda_driven_low_data;
        
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Testbench timeout");
    end

endmodule
