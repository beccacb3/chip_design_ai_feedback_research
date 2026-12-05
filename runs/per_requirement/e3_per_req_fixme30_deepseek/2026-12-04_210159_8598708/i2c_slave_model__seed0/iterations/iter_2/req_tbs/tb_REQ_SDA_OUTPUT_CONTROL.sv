`timescale 1ns/1ps

module tb_REQ_SDA_OUTPUT_CONTROL;
    reg scl;
    wire sda;
    reg sda_drive;
    reg sda_value;
    
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    assign sda = sda_drive ? sda_value : 1'bz;
    
    // Initialize bus
    task init_bus;
        begin
            scl = 1;
            sda_drive = 1;
            sda_value = 1;
            #10;
        end
    endtask
    
    // Generate start condition
    task start_condition;
        begin
            sda_drive = 1;
            sda_value = 1;
            #1;
            sda_value = 0;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Generate stop condition
    task stop_condition;
        begin
            scl = 0;
            sda_drive = 1;
            sda_value = 0;
            #1;
            scl = 1;
            #1;
            sda_value = 1;
            #1;
        end
    endtask
    
    // Send byte, keep SCL low at end for ACK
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
            sda_drive = 0;  // Release SDA for slave ACK
            #1;
        end
    endtask
    
    // Check SDA low during ACK (slave driving) - after rising edge
    task check_sda_low;
        input [255:0] check_name;
        begin
            scl = 1;  // Rising edge triggers slave ACK
            #2;  // Wait for slave to drive
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be driven low by slave", check_name);
            end
            scl = 0;  // Complete ACK cycle
            #1;
        end
    endtask
    
    // Check SDA released (high-Z)
    task check_sda_released;
        input [255:0] check_name;
        begin
            #2;
            if (sda !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be released (high-Z) by slave", check_name);
            end
        end
    endtask
    
    // Complete ACK cycle (SCL low->high->low)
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
    
    // Send address and check ACK
    task send_address_ack;
        input [7:0] addr;
        input [255:0] check_name;
        begin
            send_byte(addr);
            check_sda_low(check_name);
        end
    endtask
    
    // Send data and check ACK
    task send_data_ack;
        input [7:0] data;
        input [255:0] check_name;
        begin
            send_byte(data);
            check_sda_low(check_name);
        end
    endtask
    
    // Read data from slave (8 bits)
    task read_data;
        input [255:0] check_name;
        integer i;
        begin
            scl = 0;
            sda_drive = 0;  // Release SDA for slave to drive
            #1;
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 1;
                #1;
                if (sda === 1'bz) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - Slave should drive SDA during data transmission", check_name);
                end
                scl = 0;
                #1;
            end
        end
    endtask
    
    initial begin
        init_bus();
        
        // Test 1: Slave drives SDA low for address ACK
        $display("Test 1: Address ACK - SDA driven low");
        start_condition();
        send_address_ack(8'b0010_0000, "Address ACK");
        
        // Test 2: Slave releases SDA after ACK
        $display("Test 2: SDA released after address ACK");
        check_sda_released("After address ACK");
        
        // Test 3: Slave drives SDA low for memory address ACK
        $display("Test 3: Memory address ACK - SDA driven low");
        send_data_ack(8'h00, "Memory address ACK");
        
        // Test 4: Slave releases SDA after memory address ACK
        $display("Test 4: SDA released after memory address ACK");
        check_sda_released("After memory address ACK");
        
        // Test 5: Slave drives SDA low for data write ACK
        $display("Test 5: Data write ACK - SDA driven low");
        send_data_ack(8'hAA, "Data write ACK");
        
        // Test 6: Slave releases SDA after data write ACK
        $display("Test 6: SDA released after data write ACK");
        check_sda_released("After data write ACK");
        
        // Test 7: Read operation - slave drives SDA for data
        $display("Test 7: Read operation - slave drives SDA");
        stop_condition();
        #10;
        start_condition();
        send_address_ack(8'b0010_0001, "Read address ACK");
        send_data_ack(8'h00, "Read memory address ACK");
        
        // Repeated start for read
        start_condition();
        send_address_ack(8'b0010_0001, "Read repeated start ACK");
        
        // Slave drives data
        read_data("Read data transmission");
        
        // Test 8: Slave releases SDA after read data
        $display("Test 8: SDA released after read data");
        sda_drive = 1;
        sda_value = 0;  // Master ACK
        scl = 1;
        #1;
        scl = 0;
        #1;
        check_sda_released("After read data");
        
        // Test 9: Write operation after read
        $display("Test 9: Write operation - SDA driven low for ACKs");
        stop_condition();
        #10;
        start_condition();
        send_address_ack(8'b0010_0000, "Write address ACK");
        check_sda_released("After write address ACK");
        send_data_ack(8'h01, "Write memory address ACK");
        check_sda_released("After write memory address ACK");
        send_data_ack(8'h55, "Write data ACK");
        check_sda_released("After write data ACK");
        
        // Test 10: Non-matching address - slave releases SDA
        $display("Test 10: Non-matching address - SDA released");
        stop_condition();
        #10;
        start_condition();
        send_byte(8'b0100_0000);  // Different address
        check_sda_released("Non-matching address");
        stop_condition();
        
        // Test 11: Idle state - SDA released
        $display("Test 11: Idle state - SDA released");
        #10;
        check_sda_released("Idle state");
        
        // Test 12: Final ACK after stop/start
        $display("Test 12: Final ACK after stop/start");
        start_condition();
        send_address_ack(8'b0010_0000, "Final ACK");
        check_sda_released("After final ACK");
        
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
