`timescale 1ns/1ps

module tb_REQ_WRITE_DATA_STORAGE;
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
    logic [7:0] mem_expected [0:3];
    logic [7:0] data_byte;
    logic [7:0] read_data_var;
    
    // I2C timing
    localparam SCL_HALF_PERIOD = 10;
    localparam SETTLE_DELAY = 5;
    
    // Task: Generate start condition
    task start_condition();
        begin
            sda_drive = 1'b1;
            #(SCL_HALF_PERIOD);
            scl = 1;
            #(SCL_HALF_PERIOD);
            sda_drive = 1'b0;
            #(SCL_HALF_PERIOD);
            scl = 0;
            #(SCL_HALF_PERIOD);
            #(SETTLE_DELAY);
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #(SCL_HALF_PERIOD);
            scl = 1;
            #(SCL_HALF_PERIOD);
            sda_drive = 1'b1;
            #(SCL_HALF_PERIOD);
            scl = 0;
            #(SCL_HALF_PERIOD);
            #(SETTLE_DELAY);
        end
    endtask
    
    // Task: Send a byte and check ACK
    task send_byte(input [7:0] byte_to_send, output logic ack_received);
        begin
            logic bit_val;
            ack_received = 0;
            for (int i = 7; i >= 0; i--) begin
                bit_val = byte_to_send[i];
                sda_drive = bit_val;
                #(SCL_HALF_PERIOD);
                scl = 1;
                #(SCL_HALF_PERIOD);
                scl = 0;
                #(SCL_HALF_PERIOD);
            end
            // Release SDA for ACK
            sda_drive = 1'bz;
            #(SCL_HALF_PERIOD);
            scl = 1;
            #(SCL_HALF_PERIOD);
            ack_received = ~sda;
            scl = 0;
            #(SCL_HALF_PERIOD);
            #(SETTLE_DELAY);
        end
    endtask
    
    // Task: Write data to DUT
    task write_data(input [7:0] mem_addr, input [7:0] data_in);
        begin
            logic ack;
            // Start condition
            start_condition();
            // Send address + write bit
            send_byte({I2C_ADDR, WRITE}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in write operation");
            end
            // Send memory address
            send_byte(mem_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address");
            end
            // Send data byte
            send_byte(data_in, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte");
            end
            // Stop condition
            stop_condition();
        end
    endtask
    
    // Task: Read data from DUT
    task read_mem(input [7:0] mem_addr, output [7:0] data_out);
        begin
            logic ack;
            logic [7:0] received_data;
            // Start condition
            start_condition();
            // Send address + write bit to set memory address
            send_byte({I2C_ADDR, WRITE}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in read operation");
            end
            // Send memory address
            send_byte(mem_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in read operation");
            end
            // Repeated start
            start_condition();
            // Send address + read bit
            send_byte({I2C_ADDR, READ}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after repeated start address");
            end
            // Read data byte with proper timing
            sda_drive = 1'bz;
            #(SETTLE_DELAY);
            for (int i = 7; i >= 0; i--) begin
                #(SCL_HALF_PERIOD);
                scl = 1;
                #(SCL_HALF_PERIOD);
                received_data[i] = sda;
                scl = 0;
                #(SCL_HALF_PERIOD);
            end
            // Send ACK
            sda_drive = 1'b0;
            #(SCL_HALF_PERIOD);
            scl = 1;
            #(SCL_HALF_PERIOD);
            scl = 0;
            #(SCL_HALF_PERIOD);
            sda_drive = 1'bz;
            // Stop condition
            stop_condition();
            data_out = received_data;
        end
    endtask
    
    // Test 1: Write data to memory and verify storage
    task test_write_data_complete();
        begin
            logic [7:0] read_back;
            logic [7:0] temp_addr;
            
            // Initialize expected memory
            for (int i = 0; i < 4; i++) begin
                mem_expected[i] = 8'h00;
            end
            
            // Test writing to each memory location
            for (int addr = 0; addr < 4; addr++) begin
                data_byte = 8'hA0 + addr;
                mem_expected[addr] = data_byte;
                temp_addr = addr[7:0];
                
                // Write data
                write_data(temp_addr, data_byte);
                
                // Read back and verify
                read_mem(temp_addr, read_back);
                if (read_back !== data_byte) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Write/read mismatch at addr %0d: expected %h, got %h", 
                           addr, data_byte, read_back);
                end
            end
            
            // Verify all memory contents
            for (int addr = 0; addr < 4; addr++) begin
                temp_addr = addr[7:0];
                read_mem(temp_addr, read_back);
                if (read_back !== mem_expected[addr]) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory verification failed at addr %0d: expected %h, got %h",
                           addr, mem_expected[addr], read_back);
                end
            end
        end
    endtask
    
    // Test 2: Write multiple bytes in sequence (address increment)
    task test_write_data_in_progress();
        begin
            logic ack;
            logic [7:0] read_back;
            logic [7:0] start_addr = 8'h00;
            logic [7:0] test_data [0:3];
            logic [7:0] temp_addr;
            
            // Initialize test data
            test_data[0] = 8'h11;
            test_data[1] = 8'h22;
            test_data[2] = 8'h33;
            test_data[3] = 8'h44;
            
            // Start condition
            start_condition();
            // Send address + write bit
            send_byte({I2C_ADDR, WRITE}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in sequential write");
            end
            // Send starting memory address
            send_byte(start_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in sequential write");
            end
            
            // Write multiple data bytes
            for (int i = 0; i < 4; i++) begin
                send_byte(test_data[i], ack);
                if (!ack) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte %0d in sequential write", i);
                end
                // Update expected memory
                temp_addr = start_addr + i;
                mem_expected[temp_addr] = test_data[i];
            end
            
            // Stop condition
            stop_condition();
            
            // Verify all written data
            for (int i = 0; i < 4; i++) begin
                temp_addr = start_addr + i;
                read_mem(temp_addr, read_back);
                if (read_back !== test_data[i]) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write verification failed at addr %0d: expected %h, got %h",
                           temp_addr, test_data[i], read_back);
                end
            end
        end
    endtask
    
    // Test 3: Write data and check memory address increment
    task test_write_address_increment();
        begin
            logic [7:0] read_back;
            logic [7:0] test_data = 8'h55;
            logic [7:0] test_addr = 8'h02;
            
            // Write data at address 2
            write_data(test_addr, test_data);
            mem_expected[test_addr] = test_data;
            
            // Write another byte at address 3 (should be incremented from 2)
            write_data(8'h03, 8'h66);
            mem_expected[3] = 8'h66;
            
            // Verify both locations
            read_mem(8'h02, read_back);
            if (read_back !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment test failed at addr 2: expected 55, got %h", read_back);
            end
            
            read_mem(8'h03, read_back);
            if (read_back !== 8'h66) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment test failed at addr 3: expected 66, got %h", read_back);
            end
        end
    endtask
    
    // Test 4: Write data and verify no corruption of other memory locations
    task test_write_no_corruption();
        begin
            logic [7:0] read_back;
            logic [7:0] temp_addr;
            
            // Initialize all memory with known values
            for (int i = 0; i < 4; i++) begin
                temp_addr = i[7:0];
                write_data(temp_addr, 8'h00);
                mem_expected[i] = 8'h00;
            end
            
            // Write to address 1
            write_data(8'h01, 8'hAA);
            mem_expected[1] = 8'hAA;
            
            // Verify all other locations unchanged
            for (int i = 0; i < 4; i++) begin
                if (i != 1) begin
                    temp_addr = i[7:0];
                    read_mem(temp_addr, read_back);
                    if (read_back !== 8'h00) begin
                        $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory corruption detected at addr %0d: expected 00, got %h",
                               i, read_back);
                    end
                end
            end
            
            // Verify the written location
            read_mem(8'h01, read_back);
            if (read_back !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Write verification failed at addr 1: expected AA, got %h", read_back);
            end
        end
    endtask
    
    // Test 5: Write data with boundary address (3)
    task test_write_boundary_address();
        begin
            logic [7:0] read_back;
            
            // Write to last memory location
            write_data(8'h03, 8'hFF);
            mem_expected[3] = 8'hFF;
            
            // Verify
            read_mem(8'h03, read_back);
            if (read_back !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Boundary address write failed: expected FF, got %h", read_back);
            end
        end
    endtask
    
    // Test 6: Write data with all possible values
    task test_write_all_values();
        begin
            logic [7:0] read_back;
            
            // Test with 0x00
            write_data(8'h00, 8'h00);
            mem_expected[0] = 8'h00;
            read_mem(8'h00, read_back);
            if (read_back !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Write 0x00 failed: expected 00, got %h", read_back);
            end
            
            // Test with 0xFF
            write_data(8'h01, 8'hFF);
            mem_expected[1] = 8'hFF;
            read_mem(8'h01, read_back);
            if (read_back !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Write 0xFF failed: expected FF, got %h", read_back);
            end
            
            // Test with 0x5A
            write_data(8'h02, 8'h5A);
            mem_expected[2] = 8'h5A;
            read_mem(8'h02, read_back);
            if (read_back !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Write 0x5A failed: expected 5A, got %h", read_back);
            end
        end
    endtask
    
    // Test 7: Write data and verify ACK behavior
    task test_write_ack_behavior();
        begin
            logic ack;
            logic [7:0] read_back;
            
            // Write with ACK check
            start_condition();
            send_byte({I2C_ADDR, WRITE}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] ACK not generated for address");
            end
            
            send_byte(8'h00, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] ACK not generated for memory address");
            end
            
            send_byte(8'h77, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] ACK not generated for data byte");
            end
            
            stop_condition();
            
            // Verify data was stored
            mem_expected[0] = 8'h77;
            read_mem(8'h00, read_back);
            if (read_back !== 8'h77) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data not stored after ACK verification: expected 77, got %h", read_back);
            end
        end
    endtask
    
    // Test 8: Write data with address wrap-around
    task test_write_address_wrap();
        begin
            logic [7:0] read_back;
            
            // Write to address 3 (last location)
            write_data(8'h03, 8'h12);
            mem_expected[3] = 8'h12;
            
            // Write to address 0 (should wrap from 3 to 0)
            write_data(8'h00, 8'h34);
            mem_expected[0] = 8'h34;
            
            // Verify both
            read_mem(8'h03, read_back);
            if (read_back !== 8'h12) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address wrap test failed at addr 3: expected 12, got %h", read_back);
            end
            
            read_mem(8'h00, read_back);
            if (read_back !== 8'h34) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address wrap test failed at addr 0: expected 34, got %h", read_back);
            end
        end
    endtask
    
    // Test 9: Write data with multiple writes to same address
    task test_write_multiple_same_addr();
        begin
            logic [7:0] read_back;
            
            // Write multiple times to same address
            write_data(8'h02, 8'h01);
            write_data(8'h02, 8'h02);
            write_data(8'h02, 8'h03);
            
            // Final value should be last written
            mem_expected[2] = 8'h03;
            read_mem(8'h02, read_back);
            if (read_back !== 8'h03) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Multiple write test failed: expected 03, got %h", read_back);
            end
        end
    endtask
    
    // Test 10: Write data and verify memory address increment in sequential write
    task test_write_sequential_increment();
        begin
            logic ack;
            logic [7:0] read_back;
            logic [7:0] start_addr = 8'h01;
            
            // Start condition
            start_condition();
            // Send address + write bit
            send_byte({I2C_ADDR, WRITE}, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in sequential increment test");
            end
            // Send starting memory address
            send_byte(start_addr, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in sequential increment test");
            end
            
            // Write 3 bytes starting from address 1
            send_byte(8'h10, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 0 in sequential increment test");
            end
            mem_expected[1] = 8'h10;
            
            send_byte(8'h20, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 1 in sequential increment test");
            end
            mem_expected[2] = 8'h20;
            
            send_byte(8'h30, ack);
            if (!ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 2 in sequential increment test");
            end
            mem_expected[3] = 8'h30;
            
            stop_condition();
            
            // Verify all written data
            read_mem(8'h01, read_back);
            if (read_back !== 8'h10) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential increment verification failed at addr 1: expected 10, got %h", read_back);
            end
            
            read_mem(8'h02, read_back);
            if (read_back !== 8'h20) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential increment verification failed at addr 2: expected 20, got %h", read_back);
            end
            
            read_mem(8'h03, read_back);
            if (read_back !== 8'h30) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential increment verification failed at addr 3: expected 30, got %h", read_back);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize expected memory
        for (int i = 0; i < 4; i++) begin
            mem_expected[i] = 8'h00;
        end
        
        // Run all tests
        test_write_data_complete();
        $display("Test 1 passed: write_data_complete");
        
        test_write_data_in_progress();
        $display("Test 2 passed: write_data_in_progress");
        
        test_write_address_increment();
        $display("Test 3 passed: write_address_increment");
        
        test_write_no_corruption();
        $display("Test 4 passed: write_no_corruption");
        
        test_write_boundary_address();
        $display("Test 5 passed: write_boundary_address");
        
        test_write_all_values();
        $display("Test 6 passed: write_all_values");
        
        test_write_ack_behavior();
        $display("Test 7 passed: write_ack_behavior");
        
        test_write_address_wrap();
        $display("Test 8 passed: write_address_wrap");
        
        test_write_multiple_same_addr();
        $display("Test 9 passed: write_multiple_same_addr");
        
        test_write_sequential_increment();
        $display("Test 10 passed: write_sequential_increment");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Testbench timeout");
    end

endmodule
