`timescale 1ns/1ps

module tb_REQ_READ_DATA_SHIFT_OUT;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_out;
    
    // Pull-up on sda
    pullup(sda);
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Drive sda: when sda_drive=1, sda_out is driven; else high-Z
    assign sda = sda_drive ? sda_out : 1'bz;
    
    // Internal memory access for verification
    reg [7:0] mem_expected [0:3];
    
    // I2C transaction variables
    reg [7:0] tx_data;
    reg [7:0] rx_data;
    reg [7:0] address_byte;
    reg [7:0] mem_addr_byte;
    reg [7:0] read_data;
    integer i;
    
    // Clock generation
    initial begin
        scl = 1'b1;
        sda_drive = 1'b1;
        sda_out = 1'b1;
        #10;
        forever #5 scl = ~scl;
    end
    
    // Task: I2C start condition
    task i2c_start;
        begin
            sda_drive = 1'b1;
            sda_out = 1'b1;
            #2;
            sda_out = 1'b0;  // SDA low while SCL high
            #2;
            scl = 1'b0;      // SCL low after start
            #2;
        end
    endtask
    
    // Task: I2C stop condition
    task i2c_stop;
        begin
            sda_drive = 1'b1;
            sda_out = 1'b0;
            #2;
            scl = 1'b1;      // SCL high
            #2;
            sda_out = 1'b1;  // SDA high while SCL high
            #2;
        end
    endtask
    
    // Task: Send one byte (MSB first)
    task i2c_send_byte;
        input [7:0] byte_data;
        integer bit_idx;
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
                sda_drive = 1'b1;
                sda_out = byte_data[bit_idx];
                #2;
                scl = 1'b1;
                #4;
                scl = 1'b0;
                #2;
            end
        end
    endtask
    
    // Task: Read one byte (MSB first) and return via output
    task i2c_read_byte;
        output [7:0] byte_data;
        integer bit_idx;
        begin
            byte_data = 8'h00;
            for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
                sda_drive = 1'b0;  // Release SDA
                #2;
                scl = 1'b1;
                #2;
                byte_data[bit_idx] = sda;
                #2;
                scl = 1'b0;
                #2;
            end
        end
    endtask
    
    // Task: Send ACK (pull SDA low)
    task i2c_send_ack;
        begin
            sda_drive = 1'b1;
            sda_out = 1'b0;
            #2;
            scl = 1'b1;
            #4;
            scl = 1'b0;
            #2;
            sda_drive = 1'b0;  // Release SDA
        end
    endtask
    
    // Task: Send NACK (keep SDA high)
    task i2c_send_nack;
        begin
            sda_drive = 1'b1;
            sda_out = 1'b1;
            #2;
            scl = 1'b1;
            #4;
            scl = 1'b0;
            #2;
            sda_drive = 1'b0;  // Release SDA
        end
    endtask
    
    // Task: Check ACK from slave (SDA should be low during ACK cycle)
    task check_slave_ack;
        input [255:0] context;
        begin
            sda_drive = 1'b0;  // Release SDA
            #2;
            scl = 1'b1;
            #2;
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Slave did not ACK during %0s", context);
            end
            #2;
            scl = 1'b0;
            #2;
        end
    endtask
    
    // Task: Check NACK from slave (SDA should be high during ACK cycle)
    task check_slave_nack;
        input [255:0] context;
        begin
            sda_drive = 1'b0;  // Release SDA
            #2;
            scl = 1'b1;
            #2;
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Slave did not NACK during %0s", context);
            end
            #2;
            scl = 1'b0;
            #2;
        end
    endtask
    
    // Task: Write to DUT memory via I2C write operation
    task write_memory;
        input [7:0] mem_addr;
        input [7:0] data;
        begin
            // Start condition
            i2c_start;
            
            // Send address with write bit (0)
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write");
            
            // Send memory address
            i2c_send_byte(mem_addr);
            check_slave_ack("memory address");
            
            // Send data
            i2c_send_byte(data);
            check_slave_ack("data write");
            
            // Stop condition
            i2c_stop;
            
            // Update expected memory
            mem_expected[mem_addr] = data;
        end
    endtask
    
    // Task: Read from DUT memory via I2C read operation
    task read_memory;
        input [7:0] mem_addr;
        output [7:0] data;
        begin
            // Start condition
            i2c_start;
            
            // Send address with write bit (0) to set memory address
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write for read setup");
            
            // Send memory address
            i2c_send_byte(mem_addr);
            check_slave_ack("memory address for read");
            
            // Repeated start
            i2c_start;
            
            // Send address with read bit (1)
            address_byte = {7'b001_0000, 1'b1};
            i2c_send_byte(address_byte);
            check_slave_ack("address read");
            
            // Read data byte
            i2c_read_byte(data);
            
            // Send NACK to end read
            i2c_send_nack;
            
            // Stop condition
            i2c_stop;
        end
    endtask
    
    // Test 1: read_data_shift - Verify data shifts out correctly on each SCL cycle
    task test_read_data_shift;
        reg [7:0] read_val;
        reg [7:0] expected_val;
        integer bit_idx;
        begin
            $display("  [REQ_READ_DATA_SHIFT_OUT] Test: read_data_shift");
            
            // Initialize memory with known value
            write_memory(8'h00, 8'hA5);
            
            // Read from address 0
            read_memory(8'h00, read_val);
            
            // Verify data
            expected_val = 8'hA5;
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch: expected %h, got %h", expected_val, read_val);
            end
            
            // Verify each bit was shifted out correctly by checking SDA during read
            // Re-do read and check SDA at each bit
            i2c_start;
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write for bit check");
            i2c_send_byte(8'h00);
            check_slave_ack("memory address for bit check");
            i2c_start;
            address_byte = {7'b001_0000, 1'b1};
            i2c_send_byte(address_byte);
            check_slave_ack("address read for bit check");
            
            // Read each bit and verify
            for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
                sda_drive = 1'b0;  // Release SDA
                #2;
                scl = 1'b1;
                #2;
                if (sda !== expected_val[bit_idx]) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Bit %0d mismatch: expected %b, got %b", 
                           bit_idx, expected_val[bit_idx], sda);
                end
                #2;
                scl = 1'b0;
                #2;
            end
            
            // Send NACK and stop
            i2c_send_nack;
            i2c_stop;
            
            $display("  [REQ_READ_DATA_SHIFT_OUT] read_data_shift passed");
        end
    endtask
    
    // Test 2: read_data_complete_valid - Verify transition to data_ack and ACK for valid address
    task test_read_data_complete_valid;
        reg [7:0] read_val;
        reg [7:0] expected_val;
        begin
            $display("  [REQ_READ_DATA_SHIFT_OUT] Test: read_data_complete_valid");
            
            // Initialize memory with known values
            write_memory(8'h00, 8'h11);
            write_memory(8'h01, 8'h22);
            write_memory(8'h02, 8'h33);
            write_memory(8'h03, 8'h44);
            
            // Read from address 0, should get data and ACK
            read_memory(8'h00, read_val);
            expected_val = 8'h11;
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0: expected %h, got %h", expected_val, read_val);
            end
            
            // Read from address 1, should get data and ACK
            read_memory(8'h01, read_val);
            expected_val = 8'h22;
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 1: expected %h, got %h", expected_val, read_val);
            end
            
            // Read from address 2, should get data and ACK
            read_memory(8'h02, read_val);
            expected_val = 8'h33;
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 2: expected %h, got %h", expected_val, read_val);
            end
            
            // Read from address 3, should get data and ACK
            read_memory(8'h03, read_val);
            expected_val = 8'h44;
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 3: expected %h, got %h", expected_val, read_val);
            end
            
            $display("  [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid passed");
        end
    endtask
    
    // Test 3: read_data_complete_invalid - Verify NACK when address is out of valid range
    task test_read_data_complete_invalid;
        reg [7:0] read_val;
        begin
            $display("  [REQ_READ_DATA_SHIFT_OUT] Test: read_data_complete_invalid");
            
            // Initialize memory with known values
            write_memory(8'h00, 8'hAA);
            write_memory(8'h01, 8'hBB);
            write_memory(8'h02, 8'hCC);
            write_memory(8'h03, 8'hDD);
            
            // Read from address 4 (invalid, beyond 3)
            // Setup read
            i2c_start;
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write for invalid read");
            i2c_send_byte(8'h04);
            check_slave_ack("memory address for invalid read");
            i2c_start;
            address_byte = {7'b001_0000, 1'b1};
            i2c_send_byte(address_byte);
            check_slave_ack("address read for invalid read");
            
            // Read data byte - should get some data (undefined but we check NACK after)
            i2c_read_byte(read_val);
            
            // Check that slave NACKs after data byte (invalid address)
            check_slave_nack("data byte for invalid address");
            
            // Stop condition
            i2c_stop;
            
            // Also test address 5 and 6
            i2c_start;
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write for invalid read 5");
            i2c_send_byte(8'h05);
            check_slave_ack("memory address for invalid read 5");
            i2c_start;
            address_byte = {7'b001_0000, 1'b1};
            i2c_send_byte(address_byte);
            check_slave_ack("address read for invalid read 5");
            i2c_read_byte(read_val);
            check_slave_nack("data byte for invalid address 5");
            i2c_stop;
            
            i2c_start;
            address_byte = {7'b001_0000, 1'b0};
            i2c_send_byte(address_byte);
            check_slave_ack("address write for invalid read 6");
            i2c_send_byte(8'h06);
            check_slave_ack("memory address for invalid read 6");
            i2c_start;
            address_byte = {7'b001_0000, 1'b1};
            i2c_send_byte(address_byte);
            check_slave_ack("address read for invalid read 6");
            i2c_read_byte(read_val);
            check_slave_nack("data byte for invalid address 6");
            i2c_stop;
            
            $display("  [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'b1;
        sda_out = 1'b1;
        mem_expected[0] = 8'h00;
        mem_expected[1] = 8'h00;
        mem_expected[2] = 8'h00;
        mem_expected[3] = 8'h00;
        
        // Wait for reset
        #20;
        
        // Run tests
        test_read_data_shift;
        test_read_data_complete_valid;
        test_read_data_complete_invalid;
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Simulation timeout");
    end

endmodule
