`timescale 1ns / 1ps

module tb_REQ_WRITE_DATA_STORAGE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive;
    reg sda_drive_en;
    wire sda_in;
    assign sda = sda_drive_en ? sda_drive : 1'bz;
    assign sda_in = sda;

    // Clock generation
    localparam CLK_HALF_PERIOD = 50; // 100ns period = 10MHz
    localparam BUS_FREE_TIME = 500;  // 5us bus free time between stop and start

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Expected memory model
    reg [7:0] expected_mem [0:3];
    reg [7:0] expected_mem_adr;

    // Data array for multi-byte write tests
    reg [7:0] data_array [0:3];

    // Task to initialize testbench
    task automatic init();
    begin
        scl = 1'b1;
        sda_drive = 1'b1;
        sda_drive_en = 1'b1;
        expected_mem_adr = 8'h00;
        expected_mem[0] = 8'hXX;
        expected_mem[1] = 8'hXX;
        expected_mem[2] = 8'hXX;
        expected_mem[3] = 8'hXX;
    end
    endtask

    // Task to release bus and wait for bus free time
    task automatic bus_release();
    begin
        sda_drive_en = 1'b0;
        scl = 1'b1;
        #(BUS_FREE_TIME);
    end
    endtask

    // Task to generate start condition
    task automatic i2c_start();
    begin
        // Ensure bus is idle (both high)
        scl = 1'b1;
        sda_drive = 1'b1;
        sda_drive_en = 1'b1;
        #(CLK_HALF_PERIOD);
        // SDA goes low while SCL is high
        sda_drive = 1'b0;
        #(CLK_HALF_PERIOD);
        scl = 1'b0;
        #(CLK_HALF_PERIOD);
    end
    endtask

    // Task to generate stop condition
    task automatic i2c_stop();
    begin
        // SCL low, SDA low
        scl = 1'b0;
        sda_drive = 1'b0;
        sda_drive_en = 1'b1;
        #(CLK_HALF_PERIOD);
        // SCL high
        scl = 1'b1;
        #(CLK_HALF_PERIOD);
        // SDA goes high while SCL is high
        sda_drive = 1'b1;
        #(CLK_HALF_PERIOD);
        // Release SDA
        sda_drive_en = 1'b0;
        #(CLK_HALF_PERIOD);
    end
    endtask

    // Task to send a byte and optionally check ACK
    task automatic i2c_send_byte(input [7:0] data, output ack);
    reg [7:0] shift_reg;
    integer i;
    begin
        shift_reg = data;
        for (i = 0; i < 8; i = i + 1) begin
            // Drive data bit
            sda_drive = shift_reg[7];
            sda_drive_en = 1'b1;
            #(CLK_HALF_PERIOD / 2);
            // SCL high
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            // SCL low
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
            shift_reg = shift_reg << 1;
        end
        // Release SDA for ACK
        sda_drive_en = 1'b0;
        #(CLK_HALF_PERIOD / 2);
        // SCL high for ACK
        scl = 1'b1;
        #(CLK_HALF_PERIOD / 2);
        // Sample ACK
        ack = sda_in;
        #(CLK_HALF_PERIOD / 2);
        // SCL low
        scl = 1'b0;
        #(CLK_HALF_PERIOD / 2);
    end
    endtask

    // Task to receive a byte and send ACK/NACK
    task automatic i2c_receive_byte(output [7:0] data, input send_ack);
    integer i;
    reg bit_val;
    begin
        data = 8'h00;
        sda_drive_en = 1'b0; // Release SDA
        for (i = 0; i < 8; i = i + 1) begin
            #(CLK_HALF_PERIOD / 2);
            // SCL high
            scl = 1'b1;
            #(CLK_HALF_PERIOD / 2);
            // Sample data
            bit_val = sda_in;
            if (bit_val === 1'bz) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] SDA is high-impedance during read at bit %0d", i);
            end
            data[7-i] = bit_val;
            #(CLK_HALF_PERIOD / 2);
            // SCL low
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
        end
        // Send ACK/NACK
        sda_drive = send_ack ? 1'b0 : 1'b1;
        sda_drive_en = 1'b1;
        #(CLK_HALF_PERIOD / 2);
        scl = 1'b1;
        #(CLK_HALF_PERIOD);
        scl = 1'b0;
        #(CLK_HALF_PERIOD / 2);
        sda_drive_en = 1'b0;
    end
    endtask

    // Task to perform a complete write transaction
    task automatic i2c_write_byte(input [7:0] mem_addr, input [7:0] write_data);
    reg ack;
    begin
        // Start condition
        i2c_start();
        // Send device address + write bit (0)
        i2c_send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for device address in write transaction");
        end
        // Send memory address
        i2c_send_byte(mem_addr, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address in write transaction");
        end
        // Send data byte
        i2c_send_byte(write_data, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for data byte in write transaction");
        end
        // Stop condition
        i2c_stop();
        // Bus free time
        bus_release();
        // Update expected memory
        expected_mem[mem_addr[1:0]] = write_data;
        expected_mem_adr = mem_addr + 1;
    end
    endtask

    // Task to perform a write transaction with multiple data bytes
    task automatic i2c_write_multiple(input [7:0] start_mem_addr, input integer num_bytes);
    reg ack;
    integer i;
    reg [1:0] addr_idx;
    begin
        // Start condition
        i2c_start();
        // Send device address + write bit (0)
        i2c_send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for device address in multi-write transaction");
        end
        // Send memory address
        i2c_send_byte(start_mem_addr, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address in multi-write transaction");
        end
        // Send data bytes
        for (i = 0; i < num_bytes; i = i + 1) begin
            i2c_send_byte(data_array[i], ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for data byte %0d in multi-write transaction", i);
            end
            // Update expected memory
            addr_idx = (start_mem_addr[1:0] + i[1:0]) & 2'b11;
            expected_mem[addr_idx] = data_array[i];
        end
        // Stop condition
        i2c_stop();
        // Bus free time
        bus_release();
        expected_mem_adr = (start_mem_addr + num_bytes) & 8'hFF;
    end
    endtask

    // Task to read a byte from DUT memory via I2C read
    task automatic i2c_read_byte(input [7:0] mem_addr, output [7:0] read_data);
    reg ack;
    begin
        // Start condition
        i2c_start();
        // Send device address + write bit (0) for setting memory address
        i2c_send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for device address in read transaction (address phase)");
        end
        // Send memory address
        i2c_send_byte(mem_addr, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address in read transaction");
        end
        // Stop condition to complete the address write
        i2c_stop();
        // Bus free time
        bus_release();
        // New start for read
        i2c_start();
        // Send device address + read bit (1)
        i2c_send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for device address in read transaction (read phase)");
        end
        // Receive data byte, send NACK
        i2c_receive_byte(read_data, 1'b1);
        // Stop condition
        i2c_stop();
        // Bus free time
        bus_release();
    end
    endtask

    // Task to verify DUT memory content
    task automatic verify_memory(input [7:0] addr, input [7:0] expected_data);
    reg [7:0] read_data;
    begin
        i2c_read_byte(addr, read_data);
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address 0x%02h: expected 0x%02h, got 0x%02h",
                   addr, expected_data, read_data);
        end
    end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg ack;
        integer i;

        init();

        // Wait for initial stabilization
        #(CLK_HALF_PERIOD * 4);

        // ============================================
        // Test 1: write_data_complete
        // Verify that a single write operation correctly stores data
        // and transitions to data_ack state (implicitly via ACK)
        // ============================================
        $display("Test 1: write_data_complete - Single byte write");
        i2c_write_byte(8'h00, 8'hA5);
        // Verify the data was stored correctly
        verify_memory(8'h00, 8'hA5);

        // ============================================
        // Test 2: write_data_complete - Write to different addresses
        // ============================================
        $display("Test 2: write_data_complete - Write to address 0x01");
        i2c_write_byte(8'h01, 8'h5A);
        verify_memory(8'h01, 8'h5A);
        // Verify address 0x00 still holds previous value
        verify_memory(8'h00, 8'hA5);

        $display("Test 3: write_data_complete - Write to address 0x02");
        i2c_write_byte(8'h02, 8'h3C);
        verify_memory(8'h02, 8'h3C);

        $display("Test 4: write_data_complete - Write to address 0x03");
        i2c_write_byte(8'h03, 8'hC3);
        verify_memory(8'h03, 8'hC3);

        // Verify all memory locations
        verify_memory(8'h00, 8'hA5);
        verify_memory(8'h01, 8'h5A);
        verify_memory(8'h02, 8'h3C);
        verify_memory(8'h03, 8'hC3);

        // ============================================
        // Test 5: write_data_in_progress
        // Verify that during a multi-byte write, data is stored incrementally
        // and memory address increments after each byte
        // ============================================
        $display("Test 5: write_data_in_progress - Multi-byte write (2 bytes)");
        data_array[0] = 8'h11;
        data_array[1] = 8'h22;
        i2c_write_multiple(8'h00, 2);
        verify_memory(8'h00, 8'h11);
        verify_memory(8'h01, 8'h22);

        $display("Test 6: write_data_in_progress - Multi-byte write (4 bytes, wrap-around)");
        data_array[0] = 8'hAA;
        data_array[1] = 8'hBB;
        data_array[2] = 8'hCC;
        data_array[3] = 8'hDD;
        i2c_write_multiple(8'h02, 4);
        // Address 2 -> 0, 3 -> 1, 0 -> 2, 1 -> 3 (wrap around)
        verify_memory(8'h02, 8'hAA);
        verify_memory(8'h03, 8'hBB);
        verify_memory(8'h00, 8'hCC);
        verify_memory(8'h01, 8'hDD);

        // ============================================
        // Test 7: write_data_in_progress - Verify state transitions
        // by checking that ACK is generated after each data byte
        // ============================================
        $display("Test 7: write_data_in_progress - ACK after each data byte in multi-byte write");
        begin
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 7: No ACK for address");
            i2c_send_byte(8'h00, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 7: No ACK for mem address");
            // Send first data byte
            i2c_send_byte(8'hDE, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 7: No ACK for first data byte");
            // Send second data byte
            i2c_send_byte(8'hAD, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 7: No ACK for second data byte");
            i2c_stop();
            bus_release();
            // Verify both bytes stored
            verify_memory(8'h00, 8'hDE);
            verify_memory(8'h01, 8'hAD);
        end

        // ============================================
        // Test 8: write_data_in_progress - Memory address increment
        // Verify that after a write, the internal memory address increments
        // by performing a read from the next address without setting it explicitly
        // ============================================
        $display("Test 8: write_data_in_progress - Memory address increment verification");
        begin
            reg [7:0] rd_data;
            // Write a byte to address 0x00
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h00, ack);
            i2c_send_byte(8'hBE, ack);
            // Do NOT send stop, instead send repeated start for read
            // This should read from address 0x01 (incremented address)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 8: No ACK for read address");
            i2c_receive_byte(rd_data, 1'b1);
            i2c_stop();
            bus_release();
            // The read should return data from address 0x01 (which was previously written as 0xAD in Test 7)
            if (rd_data !== 8'hAD) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 8: Memory address increment failed. Expected 0xAD from addr 0x01, got 0x%02h", rd_data);
            end
        end

        // ============================================
        // Test 9: write_data_in_progress - Corner case: Write to last memory address (0x03)
        // and verify wrap-around to 0x00 on next write
        // ============================================
        $display("Test 9: write_data_in_progress - Memory address wrap-around at boundary");
        begin
            reg [7:0] rd_data;
            // Write to address 0x03
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h03, ack);
            i2c_send_byte(8'hF0, ack);
            // Repeated start for read (should read from address 0x00 due to wrap)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            i2c_receive_byte(rd_data, 1'b1);
            i2c_stop();
            bus_release();
            // Should read from address 0x00 (which was 0xBE from Test 8)
            if (rd_data !== 8'hBE) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 9: Memory address wrap-around failed. Expected 0xBE from addr 0x00, got 0x%02h", rd_data);
            end
        end

        // ============================================
        // Test 10: write_data_in_progress - Verify that data is not stored until full byte received
        // Incomplete transactions should not corrupt memory
        // ============================================
        $display("Test 10: write_data_in_progress - Incomplete write does not corrupt memory");
        begin
            // Read current value at address 0x00
            i2c_read_byte(8'h00, read_data);
            // Start a write but abort before data byte
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h00, ack);
            // Send only 4 bits of data, then generate stop (abnormal)
            sda_drive = 1'b0; // bit 7 = 0
            sda_drive_en = 1'b1;
            #(CLK_HALF_PERIOD / 2);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
            sda_drive = 1'b1; // bit 6 = 1
            #(CLK_HALF_PERIOD / 2);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
            sda_drive = 1'b0; // bit 5 = 0
            #(CLK_HALF_PERIOD / 2);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
            sda_drive = 1'b1; // bit 4 = 1
            #(CLK_HALF_PERIOD / 2);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD / 2);
            // Now generate stop condition (abort)
            i2c_stop();
            bus_release();
            // Read back address 0x00, should be unchanged
            i2c_read_byte(8'h00, read_data);
            if (read_data !== 8'hBE) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Test 10: Incomplete write corrupted memory. Expected 0xBE, got 0x%02h", read_data);
            end
        end

        // ============================================
        // Test 11: write_data_in_progress - Multiple sequential single-byte writes
        // Verify that each write increments address correctly
        // ============================================
        $display("Test 11: write_data_in_progress - Sequential single-byte writes");
        begin
            // Write to address 0x00
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h00, ack);
            i2c_send_byte(8'h01, ack);
            i2c_stop();
            bus_release();
            // Write to address 0x01 (explicitly set address)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h01, ack);
            i2c_send_byte(8'h02, ack);
            i2c_stop();
            bus_release();
            // Write to address 0x02
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h02, ack);
            i2c_send_byte(8'h03, ack);
            i2c_stop();
            bus_release();
            // Write to address 0x03
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            i2c_send_byte(8'h03, ack);
            i2c_send_byte(8'h04, ack);
            i2c_stop();
            bus_release();
            // Verify all
            verify_memory(8'h00, 8'h01);
            verify_memory(8'h01, 8'h02);
            verify_memory(8'h02, 8'h03);
            verify_memory(8'h03, 8'h04);
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end

endmodule
