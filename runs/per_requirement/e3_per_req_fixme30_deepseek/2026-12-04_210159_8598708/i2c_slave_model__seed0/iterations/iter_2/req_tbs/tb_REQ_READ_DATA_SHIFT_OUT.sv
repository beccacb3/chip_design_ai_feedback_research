`timescale 1ns/1ps

module tb_REQ_READ_DATA_SHIFT_OUT;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Internal signals
    logic sda_sample;
    logic [7:0] mem_data [0:3];
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] mem_addr;
    logic [2:0] bit_cnt;
    logic [7:0] sr;
    logic rw;
    logic [2:0] state;
    
    // Initialize memory
    initial begin
        mem_data[0] = 8'hA5;
        mem_data[1] = 8'h5A;
        mem_data[2] = 8'hF0;
        mem_data[3] = 8'h0F;
    end
    
    // SDA assignment
    assign sda = sda_drive;
    
    // Sample SDA
    always @(posedge scl) begin
        sda_sample <= sda;
    end
    
    // Task: Generate start condition
    task start_condition();
        begin
            // Ensure SCL is high first
            scl = 1;
            #1;
            // Drive SDA high
            sda_drive = 1'b1;
            #1;
            // Wait for SCL high
            @(posedge scl);
            #1;
            // Generate start: SDA high->low while SCL high
            sda_drive = 1'b0;
            #1;
            // Now SCL can go low
            scl = 0;
            #1;
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            // Ensure SCL is low
            scl = 0;
            #1;
            // Drive SDA low
            sda_drive = 1'b0;
            #1;
            // SCL goes high
            scl = 1;
            #1;
            // Generate stop: SDA low->high while SCL high
            sda_drive = 1'b1;
            #1;
        end
    endtask
    
    // Task: Send byte from master
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                // Set data while SCL low
                scl = 0;
                #1;
                sda_drive = data[i];
                #1;
                // Clock high
                scl = 1;
                #1;
                // Clock low
                scl = 0;
                #1;
            end
            // Release SDA for ACK
            sda_drive = 1'bz;
            #1;
            // 9th clock for ACK
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task: Read byte from slave (without ACK/NACK)
    task read_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i--) begin
                // Release SDA for slave to drive
                sda_drive = 1'bz;
                #1;
                // Clock high
                scl = 1;
                #1;
                // Sample data
                data[i] = sda;
                // Clock low
                scl = 0;
                #1;
            end
            // 9th clock for ACK/NACK
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task: Send ACK
    task send_ack();
        begin
            // Drive SDA low for ACK
            scl = 0;
            #1;
            sda_drive = 1'b0;
            #1;
            // Clock high
            scl = 1;
            #1;
            // Clock low
            scl = 0;
            #1;
            // Release SDA
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task: Send NACK
    task send_nack();
        begin
            // Release SDA for NACK
            scl = 0;
            #1;
            sda_drive = 1'bz;
            #1;
            // Clock high
            scl = 1;
            #1;
            // Clock low
            scl = 0;
            #1;
        end
    endtask
    
    // Task: Write to slave memory
    task write_mem(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            send_ack();
            send_byte(addr);
            send_ack();
            send_byte(data);
            send_ack();
            stop_condition();
        end
    endtask
    
    // Task: Read single byte from slave memory
    task read_mem(input [7:0] addr, output [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            send_ack();
            send_byte(addr);
            send_ack();
            start_condition(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Read address
            send_ack();
            read_byte(data);
            send_nack(); // NACK to stop after one byte
            stop_condition();
        end
    endtask
    
    // Test 1: read_data_shift - Verify data shifts out correctly
    task test_read_data_shift();
        logic [7:0] data;
        begin
            $display("Testing read_data_shift...");
            
            // Write test data to memory
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            write_mem(8'h02, 8'hF0);
            write_mem(8'h03, 8'h0F);
            
            // Read from address 0
            read_mem(8'h00, data);
            if (data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0: expected 0xA5, got 0x%02h", data);
            end
            
            // Read from address 1
            read_mem(8'h01, data);
            if (data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 1: expected 0x5A, got 0x%02h", data);
            end
            
            // Read from address 2
            read_mem(8'h02, data);
            if (data !== 8'hF0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 2: expected 0xF0, got 0x%02h", data);
            end
            
            // Read from address 3
            read_mem(8'h03, data);
            if (data !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 3: expected 0x0F, got 0x%02h", data);
            end
            
            $display("read_data_shift test passed");
        end
    endtask
    
    // Test 2: read_data_complete_valid - Verify complete read with valid address
    task test_read_data_complete_valid();
        logic [7:0] data;
        begin
            $display("Testing read_data_complete_valid...");
            
            // Read from valid address 0
            read_mem(8'h00, data);
            if (data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid read mismatch at addr 0: expected 0xA5, got 0x%02h", data);
            end
            
            // Read from valid address 3
            read_mem(8'h03, data);
            if (data !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid read mismatch at addr 3: expected 0x0F, got 0x%02h", data);
            end
            
            $display("read_data_complete_valid test passed");
        end
    endtask
    
    // Test 3: read_data_complete_invalid - Verify behavior with invalid address
    task test_read_data_complete_invalid();
        logic [7:0] data;
        begin
            $display("Testing read_data_complete_invalid...");
            
            // Read from invalid address (beyond 3)
            read_mem(8'h04, data);
            // Should still return data (undefined behavior), but should not crash
            // The module should handle this gracefully
            
            // Read from invalid address (0xFF)
            read_mem(8'hFF, data);
            // Should still return data (undefined behavior), but should not crash
            
            $display("read_data_complete_invalid test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        scl = 1;
        #10;
        
        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();
        
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Test timeout");
    end
    
endmodule
