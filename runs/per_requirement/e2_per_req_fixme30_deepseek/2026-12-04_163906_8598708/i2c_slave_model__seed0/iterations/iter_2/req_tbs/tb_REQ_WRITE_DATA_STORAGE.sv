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
    logic [7:0] mem_addr;
    logic [7:0] data_byte;
    logic [7:0] expected_mem [0:3];
    logic [7:0] read_data;
    logic [7:0] captured_data;
    int error_count = 0;
    
    // Initialize expected memory
    initial begin
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = 8'h00;
        end
    end
    
    // Task: Generate I2C start condition
    task i2c_start();
        sda_drive = 1'b1;
        #5;
        scl = 1'b1;
        #5;
        sda_drive = 1'b0;
        #5;
        scl = 1'b0;
        #5;
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop();
        sda_drive = 1'b0;
        #5;
        scl = 1'b1;
        #5;
        sda_drive = 1'b1;
        #5;
    endtask
    
    // Task: Send a byte and check ACK
    task send_byte(input [7:0] byte_data, output logic ack);
        int i;
        // Send MSB first
        for (i = 7; i >= 0; i--) begin
            sda_drive = byte_data[i];
            #5;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #5;
        end
        // Release SDA for ACK
        sda_drive = 1'bz;
        #5;
        scl = 1'b1;
        #5;
        // Sample ACK after settling delay
        #1;
        ack = (sda === 1'b0);
        scl = 1'b0;
        #5;
    endtask
    
    // Task: Read a byte from slave
    task read_byte(output [7:0] byte_data, input logic send_ack);
        int i;
        byte_data = 8'h00;
        sda_drive = 1'bz;
        for (i = 7; i >= 0; i--) begin
            #5;
            scl = 1'b1;
            #5;
            // Sample after settling delay
            #1;
            byte_data[i] = sda;
            scl = 1'b0;
            #5;
        end
        // Send ACK or NACK
        if (send_ack) begin
            sda_drive = 1'b0;
        end else begin
            sda_drive = 1'b1;
        end
        #5;
        scl = 1'b1;
        #5;
        scl = 1'b0;
        #5;
        sda_drive = 1'bz;
    endtask
    
    // Task: Write data to slave memory
    task write_memory(input [7:0] addr, input [7:0] data);
        logic ack;
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in write operation");
        end
        // Send memory address
        send_byte(addr, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address");
        end
        // Send data byte
        send_byte(data, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte");
        end
        // Stop condition
        i2c_stop();
        // Update expected memory
        expected_mem[addr] = data;
    endtask
    
    // Task: Read data from slave memory
    // Note: The DUT increments memory address after each write.
    // To read from a specific address, we need to write to addr-1 first,
    // then perform a read which will read from the incremented address.
    task read_memory(input [7:0] addr, output [7:0] data);
        logic ack;
        logic [7:0] setup_addr;
        
        // If addr is 0, we need to write to 0x03 (wraps around)
        if (addr == 8'h00) begin
            setup_addr = 8'h03;
        end else begin
            setup_addr = addr - 1;
        end
        
        // Start condition
        i2c_start();
        // Send address + write bit to set memory address
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in read setup");
        end
        // Send memory address (addr-1 so that after increment, it points to addr)
        send_byte(setup_addr, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in read setup");
        end
        // Repeated start
        i2c_start();
        // Send address + read bit
        send_byte({I2C_ADDR, READ}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in read operation");
        end
        // Read data byte
        read_byte(data, 1'b0); // NACK to end read
        // Stop condition
        i2c_stop();
    endtask
    
    // Test 1: Write data to memory and verify storage
    task test_write_data_complete();
        logic [7:0] read_back;
        logic ack;
        
        $display("Test 1: Write data to memory and verify storage");
        
        // Write to address 0
        write_memory(8'h00, 8'hA5);
        
        // Read back and verify
        read_memory(8'h00, read_back);
        if (read_back !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x00. Expected 0xA5, got 0x%02h", read_back);
        end
        
        // Write to address 1
        write_memory(8'h01, 8'h3C);
        
        // Read back and verify
        read_memory(8'h01, read_back);
        if (read_back !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x01. Expected 0x3C, got 0x%02h", read_back);
        end
        
        // Write to address 2
        write_memory(8'h02, 8'hFF);
        
        // Read back and verify
        read_memory(8'h02, read_back);
        if (read_back !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x02. Expected 0xFF, got 0x%02h", read_back);
        end
        
        // Write to address 3
        write_memory(8'h03, 8'h00);
        
        // Read back and verify
        read_memory(8'h03, read_back);
        if (read_back !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x03. Expected 0x00, got 0x%02h", read_back);
        end
        
        $display("Test 1 passed");
    endtask
    
    // Test 2: Write multiple bytes sequentially (address increment)
    task test_write_data_in_progress();
        logic [7:0] read_back;
        logic ack;
        
        $display("Test 2: Write multiple bytes sequentially");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in sequential write");
        end
        // Send memory address 0x00
        send_byte(8'h00, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in sequential write");
        end
        // Send data bytes sequentially
        send_byte(8'h11, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 0 in sequential write");
        end
        expected_mem[0] = 8'h11;
        
        send_byte(8'h22, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 1 in sequential write");
        end
        expected_mem[1] = 8'h22;
        
        send_byte(8'h33, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 2 in sequential write");
        end
        expected_mem[2] = 8'h33;
        
        send_byte(8'h44, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte 3 in sequential write");
        end
        expected_mem[3] = 8'h44;
        
        // Stop condition
        i2c_stop();
        
        // Verify all data
        read_memory(8'h00, read_back);
        if (read_back !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x00. Expected 0x11, got 0x%02h", read_back);
        end
        
        read_memory(8'h01, read_back);
        if (read_back !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x01. Expected 0x22, got 0x%02h", read_back);
        end
        
        read_memory(8'h02, read_back);
        if (read_back !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x02. Expected 0x33, got 0x%02h", read_back);
        end
        
        read_memory(8'h03, read_back);
        if (read_back !== 8'h44) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Sequential write mismatch at addr 0x03. Expected 0x44, got 0x%02h", read_back);
        end
        
        $display("Test 2 passed");
    endtask
    
    // Test 3: Write data and verify ACK behavior
    task test_write_ack_behavior();
        logic ack;
        logic [7:0] read_back;
        
        $display("Test 3: Write data and verify ACK behavior");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in ACK test");
        end
        // Send memory address
        send_byte(8'h01, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in ACK test");
        end
        // Send data byte
        send_byte(8'h5A, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte in ACK test");
        end
        // Stop condition
        i2c_stop();
        
        // Update expected memory
        expected_mem[1] = 8'h5A;
        
        // Read back and verify
        read_memory(8'h01, read_back);
        if (read_back !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch after ACK test. Expected 0x5A, got 0x%02h", read_back);
        end
        
        $display("Test 3 passed");
    endtask
    
    // Test 4: Write data to all addresses and verify
    task test_write_all_addresses();
        logic [7:0] read_back;
        logic [7:0] test_data [0:3];
        
        $display("Test 4: Write data to all addresses");
        
        // Test data
        test_data[0] = 8'hDE;
        test_data[1] = 8'hAD;
        test_data[2] = 8'hBE;
        test_data[3] = 8'hEF;
        
        // Write to all addresses
        for (int i = 0; i < 4; i++) begin
            write_memory(i[7:0], test_data[i]);
        end
        
        // Read back and verify all
        for (int i = 0; i < 4; i++) begin
            read_memory(i[7:0], read_back);
            if (read_back !== test_data[i]) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data mismatch at addr 0x%02h. Expected 0x%02h, got 0x%02h", i, test_data[i], read_back);
            end
        end
        
        $display("Test 4 passed");
    endtask
    
    // Test 5: Write data and verify memory address increment
    task test_address_increment();
        logic ack;
        logic [7:0] read_back;
        
        $display("Test 5: Write data and verify address increment");
        
        // Start condition
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADDR, WRITE}, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after address in increment test");
        end
        // Send memory address 0x02
        send_byte(8'h02, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after memory address in increment test");
        end
        // Send data byte
        send_byte(8'h77, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after data byte in increment test");
        end
        // Send another data byte (should go to address 0x03)
        send_byte(8'h88, ack);
        if (!ack) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK after second data byte in increment test");
        end
        // Stop condition
        i2c_stop();
        
        // Update expected memory
        expected_mem[2] = 8'h77;
        expected_mem[3] = 8'h88;
        
        // Verify data
        read_memory(8'h02, read_back);
        if (read_back !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment mismatch at addr 0x02. Expected 0x77, got 0x%02h", read_back);
        end
        
        read_memory(8'h03, read_back);
        if (read_back !== 8'h88) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment mismatch at addr 0x03. Expected 0x88, got 0x%02h", read_back);
        end
        
        $display("Test 5 passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        scl = 1'b1;
        #10;
        
        // Run tests
        test_write_data_complete();
        test_write_data_in_progress();
        test_write_ack_behavior();
        test_write_all_addresses();
        test_address_increment();
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Testbench timeout");
    end

endmodule
