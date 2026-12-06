`timescale 1ns/1ps

module tb_REQ_SLAVE_ACK_STATE;
    // DUT interface
    logic scl = 1'b1;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench signals
    logic sda_drive = 1'b1;
    logic sda_sample;
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'bz : 1'b0;
    assign sda_sample = sda;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam SETUP_TIME = 2;
    
    // Test control
    int error_count = 0;
    
    // Task: Generate start condition
    task start_condition();
        begin
            sda_drive = 1'b1;
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Send a byte (MSB first)
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl = 1'b1;
                #HALF_PERIOD;
                scl = 1'b0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Read a bit from SDA (for ACK/NACK)
    task read_bit(output bit bit_value);
        begin
            sda_drive = 1'b1; // Release SDA
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            bit_value = sda_sample;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Read a byte from SDA
    task read_byte(output [7:0] data);
        integer i;
        bit bit_val;
        begin
            data = 8'h00;
            sda_drive = 1'b1; // Release SDA
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1'b1;
                #HALF_PERIOD;
                data[i] = sda_sample;
                scl = 1'b0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Send ACK
    task send_ack();
        begin
            sda_drive = 1'b0;
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
            sda_drive = 1'b1;
        end
    endtask
    
    // Task: Send NACK
    task send_nack();
        begin
            sda_drive = 1'b1;
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Check ACK from slave
    task check_ack(input string context);
        bit ack_bit;
        begin
            read_bit(ack_bit);
            if (ack_bit !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected ACK from slave in %s", context);
            end
        end
    endtask
    
    // Task: Check NACK from slave
    task check_nack(input string context);
        bit ack_bit;
        begin
            read_bit(ack_bit);
            if (ack_bit !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected NACK from slave in %s", context);
            end
        end
    endtask
    
    // Test 1: Read after ACK - verify slave drives MSB of mem_do
    task test_read_after_ack();
        logic [7:0] read_data;
        bit ack_bit;
        begin
            $display("Starting read_after_ack test...");
            
            // Write to memory first to set known value
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack("write address");
            send_byte(8'h00); // Memory address
            check_ack("memory address");
            send_byte(8'hA5); // Data to write
            check_ack("write data");
            stop_condition();
            
            // Now read from memory
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack("read address");
            
            // After ACK, slave should transition to data state and drive MSB of mem_do
            // Read first data bit (MSB of mem_do = 0xA5[7] = 1)
            sda_drive = 1'b1; // Release SDA
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            if (sda_sample !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read after ACK: MSB of mem_do should be 1, got %b", sda_sample);
            end
            scl = 1'b0;
            #HALF_PERIOD;
            
            // Read remaining 7 bits
            read_data = 8'h00;
            read_data[7] = 1'b1;
            for (int i = 6; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1'b1;
                #HALF_PERIOD;
                read_data[i] = sda_sample;
                scl = 1'b0;
                #HALF_PERIOD;
            end
            
            if (read_data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data);
            end
            
            // Send NACK and stop
            send_nack();
            stop_condition();
            
            $display("read_after_ack test passed");
        end
    endtask
    
    // Test 2: Write after ACK - verify slave expects memory address
    task test_write_after_ack();
        logic [7:0] mem_addr;
        bit ack_bit;
        begin
            $display("Starting write_after_ack test...");
            
            // Write operation
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack("write address");
            
            // After ACK, slave should transition to get_mem_adr state
            // Send memory address and check for ACK
            send_byte(8'h01); // Memory address
            check_ack("memory address after write ACK");
            
            // Send data
            send_byte(8'h3C); // Data
            check_ack("write data");
            
            stop_condition();
            
            // Verify write was successful by reading back
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack("read address");
            
            // Read data
            read_byte(mem_addr);
            if (mem_addr !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write after ACK: data readback mismatch, expected 0x3C, got 0x%02h", mem_addr);
            end
            
            send_nack();
            stop_condition();
            
            $display("write_after_ack test passed");
        end
    endtask
    
    // Test 3: Verify bit counter reload after ACK
    task test_bit_counter_reload();
        logic [7:0] read_data;
        begin
            $display("Starting bit counter reload test...");
            
            // Write multiple bytes to verify bit counter works correctly
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack("write address");
            send_byte(8'h02); // Memory address
            check_ack("memory address");
            
            // Write 3 bytes
            send_byte(8'h11);
            check_ack("data byte 1");
            send_byte(8'h22);
            check_ack("data byte 2");
            send_byte(8'h33);
            check_ack("data byte 3");
            
            stop_condition();
            
            // Read back to verify
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack("read address");
            
            // Read first byte
            read_byte(read_data);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload: byte 1 mismatch, expected 0x11, got 0x%02h", read_data);
            end
            send_ack();
            
            // Read second byte
            read_byte(read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload: byte 2 mismatch, expected 0x22, got 0x%02h", read_data);
            end
            send_ack();
            
            // Read third byte
            read_byte(read_data);
            if (read_data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload: byte 3 mismatch, expected 0x33, got 0x%02h", read_data);
            end
            send_nack();
            
            stop_condition();
            
            $display("bit counter reload test passed");
        end
    endtask
    
    // Test 4: Verify read operation drives correct MSB immediately after ACK
    task test_read_msb_after_ack();
        logic [7:0] read_data;
        begin
            $display("Starting read MSB after ACK test...");
            
            // Write known value to memory
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack("write address");
            send_byte(8'h03); // Memory address
            check_ack("memory address");
            send_byte(8'h80); // Data with MSB=1
            check_ack("write data");
            stop_condition();
            
            // Read operation
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack("read address");
            
            // Immediately after ACK, check MSB
            sda_drive = 1'b1; // Release SDA
            #SETUP_TIME;
            scl = 1'b1;
            #HALF_PERIOD;
            if (sda_sample !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read MSB after ACK: expected 1, got %b", sda_sample);
            end
            scl = 1'b0;
            #HALF_PERIOD;
            
            // Read rest of byte
            read_data = 8'h80;
            for (int i = 6; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1'b1;
                #HALF_PERIOD;
                read_data[i] = sda_sample;
                scl = 1'b0;
                #HALF_PERIOD;
            end
            
            if (read_data !== 8'h80) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read MSB after ACK: data mismatch, expected 0x80, got 0x%02h", read_data);
            end
            
            send_nack();
            stop_condition();
            
            $display("read MSB after ACK test passed");
        end
    endtask
    
    // Test 5: Verify write operation transitions to get_mem_adr state
    task test_write_transition();
        logic [7:0] mem_addr;
        begin
            $display("Starting write transition test...");
            
            // Write operation
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack("write address");
            
            // After ACK, slave should be in get_mem_adr state
            // Send memory address and verify ACK
            send_byte(8'h04); // Memory address
            check_ack("memory address after write transition");
            
            // Send data
            send_byte(8'h5A);
            check_ack("write data");
            
            stop_condition();
            
            // Verify by reading back
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack("read address");
            
            read_byte(mem_addr);
            if (mem_addr !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write transition: data mismatch, expected 0x5A, got 0x%02h", mem_addr);
            end
            
            send_nack();
            stop_condition();
            
            $display("write transition test passed");
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize
        sda_drive = 1'b1;
        scl = 1'b1;
        #100;
        
        // Run tests
        test_read_after_ack();
        test_write_after_ack();
        test_bit_counter_reload();
        test_read_msb_after_ack();
        test_write_transition();
        
        // All tests passed
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Testbench timeout");
    end

endmodule
