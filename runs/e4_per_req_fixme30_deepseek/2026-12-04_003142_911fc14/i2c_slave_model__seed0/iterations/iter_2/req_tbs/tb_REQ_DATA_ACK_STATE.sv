`timescale 1ns/1ps

module tb_REQ_DATA_ACK_STATE;
    // DUT interface
    logic scl = 1'b1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Internal signals for monitoring
    logic sda_sample;
    assign sda = sda_drive;
    assign sda_sample = sda;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] mem_data;
    
    // Task: Generate I2C start condition
    task i2c_start();
        begin
            sda_drive = 1'b1;
            #10;
            scl = 1'b1;
            #10;
            sda_drive = 1'b0;
            #10;
            scl = 1'b0;
            #10;
        end
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop();
        begin
            sda_drive = 1'b0;
            #10;
            scl = 1'b1;
            #10;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task: Send a byte and check ACK
    task send_byte(input [7:0] data, output bit ack);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #10;
                scl = 1'b1;
                #10;
                scl = 1'b0;
                #10;
            end
            // Release SDA for ACK
            sda_drive = 1'bz;
            #10;
            scl = 1'b1;
            #10;
            ack = (sda_sample === 1'b0);
            scl = 1'b0;
            #10;
        end
    endtask
    
    // Task: Read a byte from slave
    task read_byte(output [7:0] data, input bit send_ack);
        integer i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #10;
                scl = 1'b1;
                #10;
                data[i] = sda_sample;
                scl = 1'b0;
                #10;
            end
            // Send ACK or NACK
            if (send_ack) begin
                sda_drive = 1'b0;
            end else begin
                sda_drive = 1'bz;
            end
            #10;
            scl = 1'b1;
            #10;
            scl = 1'b0;
            #10;
            sda_drive = 1'bz;
        end
    endtask
    
    // Task: Write to slave memory
    task write_mem(input [7:0] mem_addr, input [7:0] data);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write");
            send_byte(mem_addr, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address");
            send_byte(data, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data write");
            i2c_stop();
        end
    endtask
    
    // Task: Read from slave memory (handles auto-increment)
    task read_mem(input [7:0] mem_addr, output [7:0] data, input bit send_nack);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write");
            send_byte(mem_addr, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address");
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address read");
            read_byte(data, send_nack);
            i2c_stop();
        end
    endtask
    
    // Task: Read multiple bytes in a single transaction
    task read_multi_bytes(input [7:0] start_addr, output [7:0] data1, output [7:0] data2);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write");
            send_byte(start_addr, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address");
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address read");
            read_byte(data1, 1'b1); // ACK - continue
            read_byte(data2, 1'b0); // NACK - stop
            i2c_stop();
        end
    endtask
    
    // Test 1: Read continue (master sends ACK after data byte)
    task test_read_continue();
        logic [7:0] read_data1, read_data2;
        begin
            $display("Testing read_continue scenario...");
            // Write initial data to both addresses
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            
            // Read both bytes in a single transaction with ACK then NACK
            read_multi_bytes(8'h00, read_data1, read_data2);
            
            // Verify data
            if (read_data1 !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First read data mismatch. Expected 0xA5, got 0x%02h", read_data1);
            end
            if (read_data2 !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second read data mismatch. Expected 0x5A, got 0x%02h", read_data2);
            end
            $display("  read_continue: PASS");
        end
    endtask
    
    // Test 2: Read stop (master sends NACK after data byte)
    task test_read_stop();
        logic [7:0] read_data;
        begin
            $display("Testing read_stop scenario...");
            // Write initial data
            write_mem(8'h01, 8'h5A);
            
            // Read with NACK (stop)
            read_mem(8'h01, read_data, 1'b0);
            
            // Verify data
            if (read_data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch. Expected 0x5A, got 0x%02h", read_data);
            end
            
            // After NACK, slave should return to idle
            // Verify by doing a new transaction
            write_mem(8'h01, 8'hC3);
            read_mem(8'h01, read_data, 1'b0);
            if (read_data !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Post-NACK transaction failed. Expected 0xC3, got 0x%02h", read_data);
            end
            $display("  read_stop: PASS");
        end
    endtask
    
    // Test 3: Write continue (slave ACKs data and returns to data state)
    task test_write_continue();
        bit ack;
        logic [7:0] read_data;
        begin
            $display("Testing write_continue scenario...");
            
            // Write multiple bytes to same address to verify state transitions
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write");
            send_byte(8'h02, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address");
            
            // Write first data byte
            send_byte(8'h11, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after first data write");
            
            // Write second data byte (should go to next memory location)
            send_byte(8'h22, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after second data write");
            
            i2c_stop();
            
            // Verify both bytes were written correctly
            read_mem(8'h02, read_data, 1'b0);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First byte write verification failed. Expected 0x11, got 0x%02h", read_data);
            end
            
            read_mem(8'h03, read_data, 1'b0);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second byte write verification failed. Expected 0x22, got 0x%02h", read_data);
            end
            $display("  write_continue: PASS");
        end
    endtask
    
    // Test 4: Verify bit counter reload in data_ack state
    task test_bit_counter_reload();
        bit ack;
        logic [7:0] read_data;
        begin
            $display("Testing bit counter reload...");
            
            // Write 3 bytes in sequence to verify counter reloads properly
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write");
            send_byte(8'h04, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address");
            
            // Write multiple data bytes
            send_byte(8'hAA, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 1");
            send_byte(8'hBB, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 2");
            send_byte(8'hCC, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 3");
            
            i2c_stop();
            
            // Verify all bytes
            read_mem(8'h04, read_data, 1'b0);
            if (read_data !== 8'hAA) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 1 mismatch");
            read_mem(8'h05, read_data, 1'b0);
            if (read_data !== 8'hBB) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 2 mismatch");
            read_mem(8'h06, read_data, 1'b0);
            if (read_data !== 8'hCC) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 3 mismatch");
            
            $display("  bit counter reload: PASS");
        end
    endtask
    
    // Test 5: Read multiple bytes with ACK then NACK
    task test_read_multi_byte();
        logic [7:0] read_data1, read_data2;
        begin
            $display("Testing multi-byte read with ACK then NACK...");
            
            // Setup memory
            write_mem(8'h07, 8'h12);
            write_mem(8'h08, 8'h34);
            
            // Read both bytes in a single transaction
            read_multi_bytes(8'h07, read_data1, read_data2);
            
            // Verify
            if (read_data1 !== 8'h12) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First read byte mismatch. Expected 0x12, got 0x%02h", read_data1);
            if (read_data2 !== 8'h34) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second read byte mismatch. Expected 0x34, got 0x%02h", read_data2);
            
            $display("  multi-byte read: PASS");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #100;
        
        // Run tests
        test_read_continue();
        test_read_stop();
        test_write_continue();
        test_bit_counter_reload();
        test_read_multi_byte();
        
        // All tests passed
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Testbench timeout");
    end

endmodule
