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
    
    // Task to send a byte from master
    // Returns 1 if slave ACKs, 0 if NACK
    task send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            // Send 8 bits MSB first
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #2;
            end
            // Check ACK
            scl = 0;
            #1;
            sda_drive = 0;  // Release SDA for slave to drive
            #1;
            scl = 1;
            #2;
            ack = (sda === 0);
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to read a byte from slave
    // Returns the data and ACK status
    task read_byte;
        output [7:0] data;
        output ack;
        integer i;
        begin
            data = 8'h00;
            // Read 8 bits MSB first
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
            // Master sends ACK
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 0;  // ACK
            #1;
            scl = 1;
            #2;
            scl = 0;
            #1;
            ack = 1;
        end
    endtask
    
    // Test 1: Verify SDA is driven low when sda_o is 0 (ACK)
    task test_sda_driven_low;
        reg [7:0] addr_byte;
        reg ack;
        begin
            $display("Testing SDA driven low for ACK...");
            init_bus;
            start_condition;
            
            // Send address with write bit (0)
            addr_byte = {7'b001_0000, 1'b0};  // 0x20
            send_byte(addr_byte, ack);
            
            // Check that SDA is low during ACK (slave drives it)
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address");
            end
            
            // Verify SDA is low during ACK period
            // The slave should have driven SDA low
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK");
            end
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address");
            end
            
            // Send data byte
            send_byte(8'hAA, ack);
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data byte");
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA driven low test completed");
        end
    endtask
    
    // Test 2: Verify SDA is released (high-Z) when sda_o is 1
    task test_sda_released;
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg ack;
        begin
            $display("Testing SDA released (high-Z) for read...");
            init_bus;
            start_condition;
            
            // Send address with read bit (1)
            addr_byte = {7'b001_0000, 1'b1};  // 0x21
            send_byte(addr_byte, ack);
            
            if (ack !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK read address");
            end
            
            // Read data from slave
            read_byte(read_data, ack);
            
            // After read, slave should release SDA
            // Check that SDA is high-Z (not driven by slave)
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;  // Master releases SDA
            #1;
            scl = 1;
            #2;
            
            // Slave should not drive SDA when sda_o is 1
            // SDA should be high (pulled up by master or external)
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-Z) when sda_o is 1");
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA released test completed");
        end
    endtask
    
    // Test 3: Verify SDA release during idle state
    task test_sda_released_idle;
        begin
            $display("Testing SDA released in idle state...");
            init_bus;
            
            // In idle state, slave should not drive SDA
            // SDA should be high (released)
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released in idle state");
            end
            
            #10;
            $display("PASS: SDA released in idle test completed");
        end
    endtask
    
    // Test 4: Verify SDA driven low during data transmission
    task test_sda_driven_low_data;
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg ack;
        integer i;
        begin
            $display("Testing SDA driven low during data transmission...");
            init_bus;
            start_condition;
            
            // Write to memory first
            addr_byte = {7'b001_0000, 1'b0};  // Write
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);  // Memory address
            send_byte(8'h55, ack);  // Data
            
            stop_condition;
            #10;
            
            // Now read from memory
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);  // Memory address
            
            // Restart to read
            stop_condition;
            #5;
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            
            // Read data - slave should drive SDA low for data bits that are 0
            read_byte(read_data, ack);
            
            // Verify data matches what we wrote
            if (read_data !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0x%02h", read_data);
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA driven low during data transmission test completed");
        end
    endtask
    
    // Test 5: Verify SDA release after stop condition
    task test_sda_released_after_stop;
        reg [7:0] addr_byte;
        reg ack;
        begin
            $display("Testing SDA released after stop condition...");
            init_bus;
            start_condition;
            
            // Send address and data
            addr_byte = {7'b001_0000, 1'b0};
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);
            send_byte(8'hAA, ack);
            
            stop_condition;
            #10;
            
            // After stop, slave should release SDA
            sda_drive = 1;
            sda_value = 1;
            #5;
            
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released after stop condition");
            end
            
            #10;
            $display("PASS: SDA released after stop test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_sda_driven_low;
        #20;
        test_sda_released;
        #20;
        test_sda_released_idle;
        #20;
        test_sda_driven_low_data;
        #20;
        test_sda_released_after_stop;
        #20;
        
        // All tests passed
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Testbench timeout");
    end

endmodule
