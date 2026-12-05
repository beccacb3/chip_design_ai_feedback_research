`timescale 1ns/1ps

module tb_REQ_SLAVE_ACK_STATE;
    // DUT interface
    logic scl = 1;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench signals
    logic sda_drive = 1;
    logic sda_sample;
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'bz : 1'b0;
    assign sda_sample = sda;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam SETUP_TIME = 2;
    localparam ACK_SAMPLE_DELAY = 3;
    
    // Test control
    integer test_count = 0;
    
    // Task: I2C start condition
    task i2c_start;
        begin
            sda_drive = 1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 0;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: I2C stop condition
    task i2c_stop;
        begin
            sda_drive = 0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Send one byte (MSB first)
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                scl = 0;
                #HALF_PERIOD;
            end
            // Release SDA after byte
            sda_drive = 1;
        end
    endtask
    
    // Task: Read one byte from slave
    task read_byte(output [7:0] data);
        integer i;
        begin
            sda_drive = 1; // Release SDA for slave to drive
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #1; // Sample after rising edge
                data[i] = sda_sample;
                #(HALF_PERIOD - 1);
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Send ACK
    task send_ack;
        begin
            sda_drive = 0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1;
        end
    endtask
    
    // Task: Send NACK
    task send_nack;
        begin
            sda_drive = 1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Check SDA level
    task check_sda(input logic expected, input string msg);
        begin
            #1; // Wait for settling
            if (sda_sample !== expected) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected SDA=%b, got %b", msg, expected, sda_sample);
            end
        end
    endtask
    
    // Task: Check ACK from slave (sample during ACK clock)
    task check_ack(input string msg);
        begin
            // Release SDA and wait for slave to drive ACK
            sda_drive = 1;
            #ACK_SAMPLE_DELAY;
            // Sample during ACK clock
            scl = 1;
            #1;
            if (sda_sample !== 0) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected ACK (SDA=0), got SDA=%b", msg, sda_sample);
            end
            #(HALF_PERIOD - 1);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Check NACK from slave
    task check_nack(input string msg);
        begin
            sda_drive = 1;
            #ACK_SAMPLE_DELAY;
            scl = 1;
            #1;
            if (sda_sample !== 1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected NACK (SDA=1), got SDA=%b", msg, sda_sample);
            end
            #(HALF_PERIOD - 1);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Write operation - address + memory address + data
    task write_operation(input [6:0] addr, input [7:0] mem_addr, input [7:0] data);
        begin
            // Send start
            i2c_start;
            // Send address with write bit
            send_byte({addr, 1'b0});
            // Check ACK
            check_ack("Address ACK");
            // Send memory address
            send_byte(mem_addr);
            // Check ACK
            check_ack("Memory address ACK");
            // Send data
            send_byte(data);
            // Check ACK
            check_ack("Data ACK");
            // Stop
            i2c_stop;
        end
    endtask
    
    // Task: Read operation - address + memory address + repeated start + read
    task read_operation(input [6:0] addr, input [7:0] mem_addr, output [7:0] data);
        begin
            // Send start
            i2c_start;
            // Send address with write bit
            send_byte({addr, 1'b0});
            // Check ACK
            check_ack("Address ACK (write)");
            // Send memory address
            send_byte(mem_addr);
            // Check ACK
            check_ack("Memory address ACK");
            // Repeated start
            i2c_start;
            // Send address with read bit
            send_byte({addr, 1'b1});
            // Check ACK
            check_ack("Address ACK (read)");
            // Read data
            read_byte(data);
            // Send NACK
            send_nack;
            // Stop
            i2c_stop;
        end
    endtask
    
    // Test 1: Read after ACK - verify transition to data state
    task test_read_after_ack;
        logic [7:0] read_data;
        begin
            $display("  Test: read_after_ack");
            // Write data to memory first
            write_operation(7'b001_0000, 8'h00, 8'hA5);
            
            // Read operation
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h00);
            check_ack("Memory address ACK");
            
            // Repeated start for read
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Now in slave_ack state, should transition to data state
            // Read first byte - should be 0xA5
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch - Expected 0xA5, got 0x%02h", read_data);
            end
            send_nack;
            i2c_stop;
            
            $display("    Read data: 0x%02h (expected 0xA5)", read_data);
            test_count++;
        end
    endtask
    
    // Test 2: Write after ACK - verify transition to get_mem_adr state
    task test_write_after_ack;
        logic [7:0] read_data;
        begin
            $display("  Test: write_after_ack");
            // Write operation
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            
            // Now in slave_ack state, should transition to get_mem_adr state
            // Send memory address
            send_byte(8'h01);
            check_ack("Memory address ACK");
            
            // Send data
            send_byte(8'h3C);
            check_ack("Data ACK");
            i2c_stop;
            
            // Verify data was written correctly
            read_operation(7'b001_0000, 8'h01, read_data);
            if (read_data !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write verification failed - Expected 0x3C, got 0x%02h", read_data);
            end
            $display("    Write verification: 0x%02h (expected 0x3C)", read_data);
            test_count++;
        end
    endtask
    
    // Test 3: Verify bit counter reload after ACK
    task test_bit_counter_reload;
        logic [7:0] read_data;
        begin
            $display("  Test: bit_counter_reload");
            // Write multiple bytes to verify bit counter reloads correctly
            write_operation(7'b001_0000, 8'h02, 8'h11);
            write_operation(7'b001_0000, 8'h03, 8'h22);
            
            // Read back to verify
            read_operation(7'b001_0000, 8'h02, read_data);
            if (read_data !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload test - mem[0x02] Expected 0x11, got 0x%02h", read_data);
            end
            read_operation(7'b001_0000, 8'h03, read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload test - mem[0x03] Expected 0x22, got 0x%02h", read_data);
            end
            $display("    Bit counter reload verified");
            test_count++;
        end
    endtask
    
    // Test 4: Verify MSB of mem_do driven on SDA in data state
    task test_msb_driven;
        logic [7:0] read_data;
        begin
            $display("  Test: msb_driven");
            // Write data with known MSB
            write_operation(7'b001_0000, 8'h04, 8'h80); // MSB = 1
            read_operation(7'b001_0000, 8'h04, read_data);
            if (read_data !== 8'h80) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB driven test - Expected 0x80, got 0x%02h", read_data);
            end
            
            write_operation(7'b001_0000, 8'h05, 8'h7F); // MSB = 0
            read_operation(7'b001_0000, 8'h05, read_data);
            if (read_data !== 8'h7F) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB driven test - Expected 0x7F, got 0x%02h", read_data);
            end
            $display("    MSB driving verified");
            test_count++;
        end
    endtask
    
    // Test 5: Verify state transitions with different addresses
    task test_address_mismatch;
        logic [7:0] read_data;
        begin
            $display("  Test: address_mismatch");
            // Try with wrong address
            i2c_start;
            send_byte({7'b001_0001, 1'b0}); // Wrong address
            check_nack("Wrong address should NACK");
            i2c_stop;
            
            // Verify correct address still works
            write_operation(7'b001_0000, 8'h06, 8'h55);
            read_operation(7'b001_0000, 8'h06, read_data);
            if (read_data !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Address mismatch test - Expected 0x55, got 0x%02h", read_data);
            end
            $display("    Address mismatch handled correctly");
            test_count++;
        end
    endtask
    
    // Test 6: Verify consecutive read operations
    task test_consecutive_reads;
        logic [7:0] read_data;
        begin
            $display("  Test: consecutive_reads");
            // Write multiple bytes
            write_operation(7'b001_0000, 8'h07, 8'hAA);
            write_operation(7'b001_0000, 8'h08, 8'hBB);
            
            // Read first byte
            read_operation(7'b001_0000, 8'h07, read_data);
            if (read_data !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive read 1 - Expected 0xAA, got 0x%02h", read_data);
            end
            
            // Read second byte
            read_operation(7'b001_0000, 8'h08, read_data);
            if (read_data !== 8'hBB) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive read 2 - Expected 0xBB, got 0x%02h", read_data);
            end
            $display("    Consecutive reads verified");
            test_count++;
        end
    endtask
    
    // Test 7: Verify consecutive write operations
    task test_consecutive_writes;
        logic [7:0] read_data;
        begin
            $display("  Test: consecutive_writes");
            // Write multiple bytes to same address
            write_operation(7'b001_0000, 8'h09, 8'h11);
            write_operation(7'b001_0000, 8'h09, 8'h22);
            
            // Read back - should be last written value
            read_operation(7'b001_0000, 8'h09, read_data);
            if (read_data !== 8'h22) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive write - Expected 0x22, got 0x%02h", read_data);
            end
            $display("    Consecutive writes verified");
            test_count++;
        end
    endtask
    
    // Test 8: Verify read after write to same address
    task test_read_after_write_same_addr;
        logic [7:0] read_data;
        begin
            $display("  Test: read_after_write_same_addr");
            // Write then read same address
            write_operation(7'b001_0000, 8'h0A, 8'h77);
            read_operation(7'b001_0000, 8'h0A, read_data);
            if (read_data !== 8'h77) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read after write - Expected 0x77, got 0x%02h", read_data);
            end
            $display("    Read after write verified");
            test_count++;
        end
    endtask
    
    // Test 9: Verify write after read to same address
    task test_write_after_read_same_addr;
        logic [7:0] read_data;
        begin
            $display("  Test: write_after_read_same_addr");
            // Read then write same address
            read_operation(7'b001_0000, 8'h0B, read_data);
            write_operation(7'b001_0000, 8'h0B, 8'h99);
            read_operation(7'b001_0000, 8'h0B, read_data);
            if (read_data !== 8'h99) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write after read - Expected 0x99, got 0x%02h", read_data);
            end
            $display("    Write after read verified");
            test_count++;
        end
    endtask
    
    // Test 10: Verify boundary values
    task test_boundary_values;
        logic [7:0] read_data;
        begin
            $display("  Test: boundary_values");
            // Test 0x00
            write_operation(7'b001_0000, 8'h0C, 8'h00);
            read_operation(7'b001_0000, 8'h0C, read_data);
            if (read_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Boundary 0x00 - Expected 0x00, got 0x%02h", read_data);
            end
            
            // Test 0xFF
            write_operation(7'b001_0000, 8'h0D, 8'hFF);
            read_operation(7'b001_0000, 8'h0D, read_data);
            if (read_data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Boundary 0xFF - Expected 0xFF, got 0x%02h", read_data);
            end
            $display("    Boundary values verified");
            test_count++;
        end
    endtask
    
    // Test 11: Verify memory address boundary
    task test_mem_addr_boundary;
        logic [7:0] read_data;
        begin
            $display("  Test: mem_addr_boundary");
            // Test address 0x00
            write_operation(7'b001_0000, 8'h00, 8'h12);
            read_operation(7'b001_0000, 8'h00, read_data);
            if (read_data !== 8'h12) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Mem addr 0x00 - Expected 0x12, got 0x%02h", read_data);
            end
            
            // Test address 0xFF (should wrap to 0x00 since only 4 bytes)
            write_operation(7'b001_0000, 8'hFF, 8'h34);
            read_operation(7'b001_0000, 8'hFF, read_data);
            if (read_data !== 8'h34) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Mem addr 0xFF - Expected 0x34, got 0x%02h", read_data);
            end
            $display("    Memory address boundary verified");
            test_count++;
        end
    endtask
    
    // Test 12: Verify multiple ACK cycles
    task test_multiple_ack_cycles;
        logic [7:0] read_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("  Test: multiple_ack_cycles");
            // Perform multiple write/read cycles
            for (i = 0; i < 4; i++) begin
                expected_data = i * 16 + 8'hA0;
                write_operation(7'b001_0000, i[7:0], expected_data);
                read_operation(7'b001_0000, i[7:0], read_data);
                if (read_data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multiple ACK cycle %0d - Expected 0x%02h, got 0x%02h", 
                           i, expected_data, read_data);
                end
            end
            $display("    Multiple ACK cycles verified");
            test_count++;
        end
    endtask
    
    // Test 13: Verify SDA release after ACK
    task test_sda_release;
        logic [7:0] read_data;
        begin
            $display("  Test: sda_release");
            // After ACK, SDA should be released (high) before next byte
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            #1;
            check_sda(1, "SDA should be released after ACK");
            send_byte(8'h0E);
            check_ack("Memory address ACK");
            #1;
            check_sda(1, "SDA should be released after mem addr ACK");
            send_byte(8'h42);
            check_ack("Data ACK");
            i2c_stop;
            $display("    SDA release verified");
            test_count++;
        end
    endtask
    
    // Test 14: Verify read operation SDA driving
    task test_read_sda_driving;
        logic [7:0] read_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("  Test: read_sda_driving");
            // Write data with alternating bits
            write_operation(7'b001_0000, 8'h0F, 8'hAA);
            
            // Read and verify each bit
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h0F);
            check_ack("Memory address ACK");
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Read byte and check SDA during data phase
            expected_data = 8'hAA;
            sda_drive = 1;
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #1;
                if (sda_sample !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read bit %0d - Expected %b, got %b", 
                           i, expected_data[i], sda_sample);
                end
                #(HALF_PERIOD - 1);
                scl = 0;
                #HALF_PERIOD;
            end
            send_nack;
            i2c_stop;
            $display("    Read SDA driving verified");
            test_count++;
        end
    endtask
    
    // Test 15: Verify state after stop condition
    task test_state_after_stop;
        logic [7:0] read_data;
        begin
            $display("  Test: state_after_stop");
            // Perform operation and stop
            write_operation(7'b001_0000, 8'h10, 8'h5A);
            
            // Verify device still works after stop
            read_operation(7'b001_0000, 8'h10, read_data);
            if (read_data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] State after stop - Expected 0x5A, got 0x%02h", read_data);
            end
            $display("    State after stop verified");
            test_count++;
        end
    endtask
    
    // Test 16: Verify repeated start handling
    task test_repeated_start;
        logic [7:0] read_data;
        begin
            $display("  Test: repeated_start");
            // Write then read with repeated start
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h11);
            check_ack("Memory address ACK");
            send_byte(8'hC3);
            check_ack("Data ACK");
            
            // Repeated start for read
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            read_byte(read_data);
            if (read_data !== 8'hC3) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Repeated start - Expected 0xC3, got 0x%02h", read_data);
            end
            send_nack;
            i2c_stop;
            $display("    Repeated start verified");
            test_count++;
        end
    endtask
    
    // Test 17: Verify data state MSB driving for read
    task test_data_state_msb;
        logic [7:0] read_data;
        begin
            $display("  Test: data_state_msb");
            // Test with MSB=1
            write_operation(7'b001_0000, 8'h12, 8'h80);
            read_operation(7'b001_0000, 8'h12, read_data);
            if (read_data !== 8'h80) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state MSB=1 - Expected 0x80, got 0x%02h", read_data);
            end
            
            // Test with MSB=0
            write_operation(7'b001_0000, 8'h13, 8'h7F);
            read_operation(7'b001_0000, 8'h13, read_data);
            if (read_data !== 8'h7F) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state MSB=0 - Expected 0x7F, got 0x%02h", read_data);
            end
            $display("    Data state MSB verified");
            test_count++;
        end
    endtask
    
    // Test 18: Verify get_mem_adr state for write
    task test_get_mem_adr_state;
        logic [7:0] read_data;
        begin
            $display("  Test: get_mem_adr_state");
            // Write operation should go through get_mem_adr state
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            
            // Now should be in get_mem_adr state
            send_byte(8'h14);
            check_ack("Memory address ACK");
            send_byte(8'hDE);
            check_ack("Data ACK");
            i2c_stop;
            
            // Verify
            read_operation(7'b001_0000, 8'h14, read_data);
            if (read_data !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Get mem adr state - Expected 0xDE, got 0x%02h", read_data);
            end
            $display("    Get mem adr state verified");
            test_count++;
        end
    endtask
    
    // Test 19: Verify data state for read
    task test_data_state_read;
        logic [7:0] read_data;
        begin
            $display("  Test: data_state_read");
            // Read operation should go through data state
            write_operation(7'b001_0000, 8'h15, 8'hE7);
            
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h15);
            check_ack("Memory address ACK");
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Now should be in data state
            read_byte(read_data);
            if (read_data !== 8'hE7) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state read - Expected 0xE7, got 0x%02h", read_data);
            end
            send_nack;
            i2c_stop;
            $display("    Data state read verified");
            test_count++;
        end
    endtask
    
    // Test 20: Verify bit counter reload for consecutive bytes
    task test_bit_counter_consecutive;
        logic [7:0] read_data;
        begin
            $display("  Test: bit_counter_consecutive");
            // Write multiple bytes in one transaction
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            send_byte(8'h16);
            check_ack("Memory address ACK");
            send_byte(8'h01);
            check_ack("Data ACK 1");
            send_byte(8'h02);
            check_ack("Data ACK 2");
            send_byte(8'h03);
            check_ack("Data ACK 3");
            i2c_stop;
            
            // Verify all bytes written
            read_operation(7'b001_0000, 8'h16, read_data);
            if (read_data !== 8'h03) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter consecutive - Expected 0x03, got 0x%02h", read_data);
            end
            $display("    Bit counter consecutive verified");
            test_count++;
        end
    endtask
    
    // Initial block to run all tests
    initial begin
        $display("Starting REQ_SLAVE_ACK_STATE tests...");
        
        // Initialize bus
        sda_drive = 1;
        scl = 1;
        #100;
        
        // Run all tests
        test_read_after_ack;
        test_write_after_ack;
        test_bit_counter_reload;
        test_msb_driven;
        test_address_mismatch;
        test_consecutive_reads;
        test_consecutive_writes;
        test_read_after_write_same_addr;
        test_write_after_read_same_addr;
        test_boundary_values;
        test_mem_addr_boundary;
        test_multiple_ack_cycles;
        test_sda_release;
        test_read_sda_driving;
        test_state_after_stop;
        test_repeated_start;
        test_data_state_msb;
        test_get_mem_adr_state;
        test_data_state_read;
        test_bit_counter_consecutive;
        
        // All tests passed
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $display("Total tests run: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Testbench timeout");
    end

endmodule
