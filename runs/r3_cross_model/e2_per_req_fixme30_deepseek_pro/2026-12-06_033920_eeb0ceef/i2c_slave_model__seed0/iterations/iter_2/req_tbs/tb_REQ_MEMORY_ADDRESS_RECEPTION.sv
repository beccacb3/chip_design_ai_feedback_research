`timescale 1ns / 1ps

module tb_REQ_MEMORY_ADDRESS_RECEPTION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;
    reg sda_drv_en;
    wire sda_in;

    // Assign sda as inout
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Testbench tasks
    task automatic i2c_start;
        begin
            // Ensure bus is idle (both high)
            sda_drv_en = 1;
            sda_drv = 1;
            scl = 1;
            #(CLK_PERIOD/2);
            // SDA goes low while SCL is high
            sda_drv = 0;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
        end
    endtask

    task automatic i2c_stop;
        begin
            // SDA low, SCL low
            sda_drv_en = 1;
            sda_drv = 0;
            scl = 0;
            #(CLK_PERIOD/2);
            // SCL high
            scl = 1;
            #(CLK_PERIOD/2);
            // SDA goes high while SCL is high
            sda_drv = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drv_en = 0;
        end
    endtask

    task automatic i2c_write_byte(input [7:0] data, output ack);
        integer i;
        begin
            sda_drv_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data[i];
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Release SDA for ACK
            sda_drv_en = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            ack = sda_in;
            scl = 0;
            #(CLK_PERIOD/2);
        end
    endtask

    task automatic i2c_read_byte(input ack, output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            sda_drv_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD/2);
                data[i] = sda_in;
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Send ACK/NACK
            sda_drv_en = 1;
            sda_drv = ack ? 1'b0 : 1'b1;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drv_en = 0;
        end
    endtask

    // Main test sequence
    initial begin
        reg ack;
        reg [7:0] read_data;
        integer i;
        reg [7:0] expected_data;

        // Initialize signals
        scl = 0;
        sda_drv_en = 0;
        sda_drv = 1;

        // Wait for initial stabilization
        #100;

        // ============================================
        // Test 1: implemented_memory_address
        // Write operation with valid memory address 0x02 (within 0-15)
        // ============================================
        $display("Test 1: implemented_memory_address - Write with valid address 0x02");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0x02 (valid, within 0-15)
        i2c_write_byte(8'h02, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid memory address 0x02");
        end

        // Send some data to complete the write
        i2c_write_byte(8'hAA, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte");
        end

        i2c_stop();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: acknowledged_out_of_range_address
        // Write operation with out-of-range address 0x10 (16 decimal, outside 0-15)
        // Specification: valid range is 0-15, so 0x10 should be NACKed
        // ============================================
        $display("Test 2: acknowledged_out_of_range_address - Write with address 0x10");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0x10 (outside valid range 0-15 per spec)
        i2c_write_byte(8'h10, ack);
        // Per specification, addresses outside 0-15 should NOT be acknowledged
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not NACK out-of-range address 0x10 (expected NACK=1, got ACK=%0d)", ack);
        end

        i2c_stop();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: rejected_address
        // Write operation with another out-of-range address 0xFF
        // ============================================
        $display("Test 3: rejected_address - Write with out-of-range address 0xFF");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0xFF (out of range)
        i2c_write_byte(8'hFF, ack);
        // Per specification, addresses outside 0-15 should NOT be acknowledged
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not NACK out-of-range address 0xFF (expected NACK=1, got ACK=%0d)", ack);
        end

        i2c_stop();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Boundary check - address 0x00 (valid, lower boundary)
        // ============================================
        $display("Test 4: Boundary check - address 0x00 (valid, lower boundary)");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h00, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid boundary address 0x00");
        end

        i2c_write_byte(8'hBB, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after address 0x00");
        end

        i2c_stop();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Boundary check - address 0x0F (valid, upper boundary 15)
        // ============================================
        $display("Test 5: Boundary check - address 0x0F (valid, upper boundary)");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h0F, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid boundary address 0x0F");
        end

        i2c_write_byte(8'hCC, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after address 0x0F");
        end

        i2c_stop();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Boundary check - address 0x10 (first out-of-range)
        // ============================================
        $display("Test 6: Boundary check - address 0x10 (first out-of-range)");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h10, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not NACK out-of-range address 0x10 (expected NACK=1, got ACK=%0d)", ack);
        end

        i2c_stop();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Read operation - memory address reception
        // Read operation also requires memory address reception
        // ============================================
        $display("Test 7: Read operation - memory address reception");
        i2c_start();
        // Send slave address + read bit (1)
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read");
        end

        // Read a byte (master reads from slave)
        i2c_read_byte(1'b1, read_data); // NACK after read
        i2c_stop();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: Multiple valid addresses in sequence
        // ============================================
        $display("Test 8: Multiple valid addresses in sequence");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h01, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x01");
        end

        i2c_write_byte(8'h11, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte");
        end

        i2c_stop();

        // New transaction with different valid address
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address in second transaction");
        end

        i2c_write_byte(8'h02, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x02 in second transaction");
        end

        i2c_write_byte(8'h22, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte in second transaction");
        end

        i2c_stop();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: Out-of-range address followed by stop, then valid address
        // ============================================
        $display("Test 9: Out-of-range then valid address");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h20, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not NACK out-of-range address 0x20 (expected NACK=1, got ACK=%0d)", ack);
        end

        i2c_stop();

        // New transaction with valid address
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address after out-of-range");
        end

        i2c_write_byte(8'h03, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x03 after out-of-range");
        end

        i2c_write_byte(8'h33, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after valid address");
        end

        i2c_stop();
        $display("Test 9 PASSED");

        // ============================================
        // Test 10: Verify memory address storage by reading back
        // Write to address 0x00, then verify via read
        // ============================================
        $display("Test 10: Verify memory address storage by reading back");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h00, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK memory address 0x00");
        end

        i2c_write_byte(8'h5A, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte 0x5A");
        end

        i2c_stop();

        // Now read from address 0x00 to verify stored data
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read");
        end

        i2c_read_byte(1'b1, read_data);
        if (read_data !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read back data mismatch: expected 0x5A, got 0x%02h", read_data);
        end

        i2c_stop();
        $display("Test 10 PASSED");

        // ============================================
        // Test 11: Write to all valid addresses (0-15) and verify
        // ============================================
        $display("Test 11: Write to all valid addresses and verify");
        for (i = 0; i < 16; i = i + 1) begin
            i2c_start();
            i2c_write_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for addr %0d", i);
            end

            i2c_write_byte(i[7:0], ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK memory address %0d", i);
            end

            i2c_write_byte(8'hA0 + i[7:0], ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte for addr %0d", i);
            end

            i2c_stop();
        end

        // Verify all addresses
        for (i = 0; i < 16; i = i + 1) begin
            i2c_start();
            i2c_write_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read addr %0d", i);
            end

            i2c_read_byte(1'b1, read_data);
            expected_data = 8'hA0 + i[7:0];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read back data mismatch at addr %0d: expected 0x%02h, got 0x%02h",
                       i, expected_data, read_data);
            end

            i2c_stop();
        end
        $display("Test 11 PASSED");

        // ============================================
        // Test 12: Address 0x0E and 0x0F boundary writes
        // ============================================
        $display("Test 12: Address 0x0E and 0x0F boundary writes");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h0E, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x0E");
        end

        i2c_write_byte(8'hDE, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte for address 0x0E");
        end

        i2c_stop();

        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for 0x0F");
        end

        i2c_write_byte(8'h0F, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x0F");
        end

        i2c_write_byte(8'hEF, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte for address 0x0F");
        end

        i2c_stop();

        // Verify
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read 0x0E");
        end

        i2c_read_byte(1'b1, read_data);
        if (read_data !== 8'hDE) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read back data mismatch at addr 0x0E: expected 0xDE, got 0x%02h", read_data);
        end

        i2c_stop();

        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read 0x0F");
        end

        i2c_read_byte(1'b1, read_data);
        if (read_data !== 8'hEF) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read back data mismatch at addr 0x0F: expected 0xEF, got 0x%02h", read_data);
        end

        i2c_stop();
        $display("Test 12 PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
