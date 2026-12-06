`timescale 1ns/1ps

module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'b1;  // default high (released)
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA tri-state driver
    assign sda = sda_drive ? 1'bz : 1'b0;
    
    // Testbench control
    logic sda_read;
    logic [7:0] received_byte;
    logic [7:0] mem_addr;
    logic [7:0] mem_data;
    logic ack_received;
    integer errors = 0;
    
    // Clock generation
    always #5 scl = ~scl;
    
    // Task: Initialize bus
    task init_bus();
        sda_drive = 1'b1;
        scl = 1'b1;
        #10;
    endtask
    
    // Task: Generate start condition
    task start_cond();
        sda_drive = 1'b1;
        #2;
        sda_drive = 1'b0;
        #2;
        scl = 1'b0;
        #2;
    endtask
    
    // Task: Generate stop condition
    task stop_cond();
        scl = 1'b0;
        #2;
        sda_drive = 1'b0;
        #2;
        scl = 1'b1;
        #2;
        sda_drive = 1'b1;
        #2;
    endtask
    
    // Task: Send one byte (MSB first)
    task send_byte(input [7:0] byte_data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                scl = 1'b0;
                #2;
                sda_drive = byte_data[i];
                #2;
                scl = 1'b1;
                #4;
            end
            scl = 1'b0;
            #2;
        end
    endtask
    
    // Task: Read ACK from slave
    task read_ack(output logic ack);
        begin
            sda_drive = 1'b1;  // release SDA
            #2;
            scl = 1'b1;
            #4;
            ack = sda;
            scl = 1'b0;
            #2;
        end
    endtask
    
    // Task: Read one byte from slave (MSB first)
    task read_byte(output logic [7:0] byte_data);
        integer i;
        begin
            sda_drive = 1'b1;  // release SDA
            byte_data = 8'h00;
            for (i = 7; i >= 0; i--) begin
                scl = 1'b0;
                #2;
                scl = 1'b1;
                #4;
                byte_data[i] = sda;
                scl = 1'b0;
                #2;
            end
        end
    endtask
    
    // Task: Send ACK from master
    task master_ack();
        begin
            scl = 1'b0;
            #2;
            sda_drive = 1'b0;
            #2;
            scl = 1'b1;
            #4;
            scl = 1'b0;
            #2;
            sda_drive = 1'b1;
            #2;
        end
    endtask
    
    // Task: Send NACK from master
    task master_nack();
        begin
            scl = 1'b0;
            #2;
            sda_drive = 1'b1;
            #2;
            scl = 1'b1;
            #4;
            scl = 1'b0;
            #2;
        end
    endtask
    
    // Task: Write to memory address (full write operation)
    task write_mem(input [7:0] addr, input [7:0] data, output logic ack_addr, output logic ack_mem, output logic ack_data);
        logic [7:0] addr_byte;
        begin
            // Start condition
            start_cond();
            
            // Send address + write bit (0)
            addr_byte = {7'b001_0000, 1'b0};
            send_byte(addr_byte);
            read_ack(ack_addr);
            
            // Send memory address
            send_byte(addr);
            read_ack(ack_mem);
            
            // Send data
            send_byte(data);
            read_ack(ack_data);
            
            // Stop condition
            stop_cond();
        end
    endtask
    
    // Task: Read from memory address (full read operation)
    task read_mem(input [7:0] addr, output logic [7:0] data, output logic ack_addr, output logic ack_mem);
        logic [7:0] addr_byte;
        begin
            // Start condition
            start_cond();
            
            // Send address + write bit (0) to set memory address
            addr_byte = {7'b001_0000, 1'b0};
            send_byte(addr_byte);
            read_ack(ack_addr);
            
            // Send memory address
            send_byte(addr);
            read_ack(ack_mem);
            
            // Stop condition
            stop_cond();
            
            // Start condition again for read
            start_cond();
            
            // Send address + read bit (1)
            addr_byte = {7'b001_0000, 1'b1};
            send_byte(addr_byte);
            read_ack(ack_addr);
            
            // Read data
            read_byte(data);
            master_nack();
            
            // Stop condition
            stop_cond();
        end
    endtask
    
    // Test 1: Implemented memory address (write to address 0)
    task test_implemented_memory_address();
        logic ack_addr, ack_mem, ack_data;
        logic [7:0] read_data;
        begin
            $display("Test 1: Implemented memory address (write to address 0)");
            init_bus();
            
            // Write data 0xAA to address 0x00
            write_mem(8'h00, 8'hAA, ack_addr, ack_mem, ack_data);
            
            // Check ACKs
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received");
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK not received for valid address 0x00");
            if (!ack_data) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data ACK not received");
            
            // Read back to verify
            read_mem(8'h00, read_data, ack_addr, ack_mem);
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received during read");
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK not received during read");
            if (read_data !== 8'hAA) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read data mismatch: expected 0xAA, got 0x%02h", read_data);
            
            $display("  PASS: Memory address 0x00 acknowledged and data written/read correctly");
        end
    endtask
    
    // Test 2: Acknowledged out-of-range address (address 15 is valid, address 16 is not)
    task test_acknowledged_out_of_range_address();
        logic ack_addr, ack_mem, ack_data;
        logic [7:0] read_data;
        begin
            $display("Test 2: Acknowledged out-of-range address (address 15)");
            init_bus();
            
            // Write data 0x55 to address 0x0F (15 - valid)
            write_mem(8'h0F, 8'h55, ack_addr, ack_mem, ack_data);
            
            // Check ACKs
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received");
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK not received for valid address 0x0F");
            if (!ack_data) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data ACK not received");
            
            // Read back to verify
            read_mem(8'h0F, read_data, ack_addr, ack_mem);
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received during read");
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK not received during read");
            if (read_data !== 8'h55) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read data mismatch: expected 0x55, got 0x%02h", read_data);
            
            $display("  PASS: Memory address 0x0F acknowledged and data written/read correctly");
        end
    endtask
    
    // Test 3: Rejected address (address 16 and above)
    task test_rejected_address();
        logic ack_addr, ack_mem, ack_data;
        logic [7:0] read_data;
        begin
            $display("Test 3: Rejected address (address 16)");
            init_bus();
            
            // Try to write to address 0x10 (16 - out of range)
            write_mem(8'h10, 8'h33, ack_addr, ack_mem, ack_data);
            
            // Check ACKs
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received");
            if (ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK should NOT be received for out-of-range address 0x10");
            
            // Try to write to address 0xFF (255 - out of range)
            init_bus();
            write_mem(8'hFF, 8'h44, ack_addr, ack_mem, ack_data);
            
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received");
            if (ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK should NOT be received for out-of-range address 0xFF");
            
            $display("  PASS: Out-of-range addresses 0x10 and 0xFF correctly rejected");
        end
    endtask
    
    // Test 4: Boundary test - address 0 and address 15 are valid
    task test_boundary_addresses();
        logic ack_addr, ack_mem, ack_data;
        logic [7:0] read_data;
        begin
            $display("Test 4: Boundary addresses (0 and 15)");
            
            // Test address 0
            init_bus();
            write_mem(8'h00, 8'h11, ack_addr, ack_mem, ack_data);
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x00 should be acknowledged");
            
            // Test address 15
            init_bus();
            write_mem(8'h0F, 8'h22, ack_addr, ack_mem, ack_data);
            if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x0F should be acknowledged");
            
            // Test address 16 (just above boundary)
            init_bus();
            write_mem(8'h10, 8'h33, ack_addr, ack_mem, ack_data);
            if (ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x10 should NOT be acknowledged");
            
            $display("  PASS: Boundary addresses correctly handled");
        end
    endtask
    
    // Test 5: Multiple memory address writes to different valid addresses
    task test_multiple_addresses();
        logic ack_addr, ack_mem, ack_data;
        logic [7:0] read_data;
        logic [7:0] addr_tmp;
        logic [7:0] data_tmp;
        integer i;
        begin
            $display("Test 5: Multiple valid memory addresses");
            
            for (i = 0; i < 16; i++) begin
                addr_tmp = i[7:0];
                data_tmp = (i*2)[7:0];
                init_bus();
                write_mem(addr_tmp, data_tmp, ack_addr, ack_mem, ack_data);
                if (!ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address %0d should be acknowledged", i);
            end
            
            // Verify a few addresses
            init_bus();
            read_mem(8'h05, read_data, ack_addr, ack_mem);
            if (read_data !== 8'h0A) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 5 data mismatch: expected 0x0A, got 0x%02h", read_data);
            
            init_bus();
            read_mem(8'h0A, read_data, ack_addr, ack_mem);
            if (read_data !== 8'h14) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 10 data mismatch: expected 0x14, got 0x%02h", read_data);
            
            $display("  PASS: All 16 valid addresses acknowledged and data stored correctly");
        end
    endtask
    
    // Test 6: Verify no ACK for out-of-range addresses in read operation
    task test_read_out_of_range();
        logic ack_addr, ack_mem;
        logic [7:0] read_data;
        begin
            $display("Test 6: Read from out-of-range address");
            init_bus();
            
            // Try to read from address 16
            read_mem(8'h10, read_data, ack_addr, ack_mem);
            if (!ack_addr) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address ACK not received during read");
            if (ack_mem) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address ACK should NOT be received for out-of-range address 0x10 during read");
            
            $display("  PASS: Out-of-range address correctly rejected during read operation");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_MEMORY_ADDRESS_RECEPTION tests...");
        
        // Run all tests
        test_implemented_memory_address();
        test_acknowledged_out_of_range_address();
        test_rejected_address();
        test_boundary_addresses();
        test_multiple_addresses();
        test_read_out_of_range();
        
        // All tests passed
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Testbench timeout");
    end

endmodule
