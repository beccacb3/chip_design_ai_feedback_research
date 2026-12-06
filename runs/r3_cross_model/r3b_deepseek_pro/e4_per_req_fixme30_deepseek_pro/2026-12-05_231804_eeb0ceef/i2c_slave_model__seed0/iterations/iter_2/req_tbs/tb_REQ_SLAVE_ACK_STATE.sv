`timescale 1ns / 1ps

module tb_REQ_SLAVE_ACK_STATE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;
    reg sda_drv_en;
    wire sda_in;
    reg [7:0] mem_expected [0:3]; // Expected memory contents

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // SDA control: when sda_drv_en is 1, drive sda with sda_drv; otherwise release (high-Z)
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #500 scl = ~scl; // 1MHz clock (period 1000ns)
    end

    // Task: Generate start condition
    task automatic gen_start();
        sda_drv_en = 1'b1;
        sda_drv = 1'b1;
        @(posedge scl);
        #100; // Ensure setup time
        sda_drv = 1'b0;
        #100;
        @(negedge scl);
        #100;
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        sda_drv_en = 1'b1;
        sda_drv = 1'b0;
        @(posedge scl);
        #100;
        sda_drv = 1'b1;
        #100;
        @(negedge scl);
        #100;
        sda_drv_en = 1'b0; // Release SDA after stop
    endtask

    // Task: Send a byte and optionally check for ACK from slave
    task automatic send_byte(input [7:0] data, input bit check_ack);
        integer i;
        sda_drv_en = 1'b1;
        for (i = 7; i >= 0; i--) begin
            sda_drv = data[i];
            @(negedge scl);
            #100;
            @(posedge scl);
            #100;
        end
        // Release SDA for ACK bit
        sda_drv_en = 1'b0;
        @(negedge scl);
        #100;
        @(posedge scl);
        // Wait for DUT internal delays (#1/#2) to propagate ACK
        // Sample near the end of the SCL high period to allow DUT to drive SDA
        #400;
        if (check_ack) begin
            // Sample SDA during ACK bit (should be low if slave acknowledges)
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected ACK (SDA low) but got %b", sda_in);
            end
        end
        @(negedge scl);
        #100;
    endtask

    // Task: Read a byte from slave and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data, input bit send_ack);
        integer i;
        sda_drv_en = 1'b0; // Release SDA, slave will drive
        for (i = 7; i >= 0; i--) begin
            @(negedge scl);
            #100;
            @(posedge scl);
            // Wait for DUT to drive SDA with internal delays
            #400;
            data[i] = sda_in;
        end
        // Send ACK or NACK
        sda_drv_en = 1'b1;
        sda_drv = send_ack ? 1'b0 : 1'b1;
        @(negedge scl);
        #100;
        @(posedge scl);
        #100;
        @(negedge scl);
        #100;
        sda_drv_en = 1'b0;
    endtask

    // Task: Perform a write transaction to a specific memory address
    task automatic i2c_write(input [6:0] dev_addr, input [7:0] mem_addr, input [7:0] wdata);
        gen_start();
        // Send device address with write bit (0)
        send_byte({dev_addr, 1'b0}, 1'b1);
        // Send memory address
        send_byte(mem_addr, 1'b1);
        // Send data byte
        send_byte(wdata, 1'b1);
        gen_stop();
        // Update expected memory
        mem_expected[mem_addr[1:0]] = wdata;
    endtask

    // Task: Perform a read transaction from a specific memory address
    task automatic i2c_read(input [6:0] dev_addr, input [7:0] mem_addr, output [7:0] rdata);
        gen_start();
        // Send device address with write bit (0) to set memory address
        send_byte({dev_addr, 1'b0}, 1'b1);
        // Send memory address
        send_byte(mem_addr, 1'b1);
        // Generate repeated start
        gen_start();
        // Send device address with read bit (1)
        send_byte({dev_addr, 1'b1}, 1'b1);
        // Read data byte, send NACK after
        read_byte(rdata, 1'b0);
        gen_stop();
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg [7:0] test_data;
        integer i;

        // Initialize
        sda_drv_en = 1'b0;
        sda_drv = 1'b1;
        for (i = 0; i < 4; i++) begin
            mem_expected[i] = 8'h00;
        end

        // Wait for initial stabilization
        #2000;

        $display("=== Test 1: Write operation - verify transition to get_mem_adr state ===");
        // Write known data to memory address 0
        test_data = 8'hA5;
        i2c_write(I2C_ADR, 8'h00, test_data);
        // Verify memory was written correctly by reading back
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write operation failed. Expected 0x%h, got 0x%h", test_data, read_data);
        end
        $display("Write operation successful: wrote 0x%h to addr 0, read back 0x%h", test_data, read_data);

        $display("=== Test 2: Read operation - verify transition to data state and MSB of mem_do on SDA ===");
        // Write a different value to memory address 1
        test_data = 8'h5A;
        i2c_write(I2C_ADR, 8'h01, test_data);
        // Now perform a read from address 1 and verify the data
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read operation failed. Expected 0x%h, got 0x%h", test_data, read_data);
        end
        $display("Read operation successful: wrote 0x%h to addr 1, read back 0x%h", test_data, read_data);

        $display("=== Test 3: Verify bit counter reload for next byte after slave_ack (write) ===");
        // Write multiple bytes to consecutive addresses to ensure bit counter reloads correctly
        i2c_write(I2C_ADR, 8'h00, 8'h11);
        i2c_write(I2C_ADR, 8'h01, 8'h22);
        i2c_write(I2C_ADR, 8'h02, 8'h33);
        i2c_write(I2C_ADR, 8'h03, 8'h44);
        // Read back all addresses
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== 8'h11) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 0. Expected 0x11, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h22) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 1. Expected 0x22, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h02, read_data);
        if (read_data !== 8'h33) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 2. Expected 0x33, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h03, read_data);
        if (read_data !== 8'h44) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 3. Expected 0x44, got 0x%h", read_data);
        $display("Multi-write test passed: all addresses contain correct data");

        $display("=== Test 4: Verify bit counter reload for next byte after slave_ack (read) ===");
        // Perform multiple reads to ensure bit counter reloads correctly for read operations
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== 8'h11) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 0. Expected 0x11, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h22) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 1. Expected 0x22, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h02, read_data);
        if (read_data !== 8'h33) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 2. Expected 0x33, got 0x%h", read_data);
        i2c_read(I2C_ADR, 8'h03, read_data);
        if (read_data !== 8'h44) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 3. Expected 0x44, got 0x%h", read_data);
        $display("Multi-read test passed: all addresses returned correct data");

        $display("=== Test 5: Verify MSB of mem_do is driven on SDA during read data state ===");
        // Write a value with known MSB (1) and verify it appears on SDA during read
        test_data = 8'h80; // MSB = 1
        i2c_write(I2C_ADR, 8'h00, test_data);
        // Perform a read and capture the first bit (MSB) manually
        begin
            integer j;
            reg [7:0] captured_byte;
            gen_start();
            send_byte({I2C_ADR, 1'b0}, 1'b1); // Set mem address to 0
            send_byte(8'h00, 1'b1);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, 1'b1); // Read operation
            // Now capture the first bit (MSB) during the data state
            sda_drv_en = 1'b0;
            // The first bit should appear on SDA after the ACK bit of the read address
            // Wait for the ACK bit to complete
            @(negedge scl); // ACK bit done, now entering data state
            #100;
            @(posedge scl); // First data bit (MSB) should be valid
            // Wait for DUT internal delays to drive SDA
            #400;
            if (sda_in !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB of mem_do not driven correctly on SDA. Expected 1, got %b", sda_in);
            end
            // Capture remaining bits
            captured_byte[7] = sda_in;
            for (j = 6; j >= 0; j--) begin
                @(negedge scl);
                #100;
                @(posedge scl);
                #400;
                captured_byte[j] = sda_in;
            end
            // Send NACK
            sda_drv_en = 1'b1;
            sda_drv = 1'b1;
            @(negedge scl);
            #100;
            @(posedge scl);
            #100;
            @(negedge scl);
            #100;
            sda_drv_en = 1'b0;
            gen_stop();
            if (captured_byte !== test_data) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Captured byte mismatch. Expected 0x%h, got 0x%h", test_data, captured_byte);
            end
        end
        $display("MSB verification passed: MSB of mem_do correctly driven on SDA");

        $display("=== Test 6: Verify write_after_ack scenario with different data patterns ===");
        // Test various data patterns to ensure write path works correctly
        test_data = 8'hFF;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0xFF failed. Expected 0x%h, got 0x%h", test_data, read_data);

        test_data = 8'h00;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0x00 failed. Expected 0x%h, got 0x%h", test_data, read_data);

        test_data = 8'h55;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0x55 failed. Expected 0x%h, got 0x%h", test_data, read_data);

        test_data = 8'hAA;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0xAA failed. Expected 0x%h, got 0x%h", test_data, read_data);
        $display("Write pattern tests passed");

        $display("=== Test 7: Verify read_after_ack scenario with different data patterns ===");
        // Write patterns and verify reads
        i2c_write(I2C_ADR, 8'h01, 8'hFF);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'hFF) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0xFF failed. Expected 0xFF, got 0x%h", read_data);

        i2c_write(I2C_ADR, 8'h01, 8'h00);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h00) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0x00 failed. Expected 0x00, got 0x%h", read_data);

        i2c_write(I2C_ADR, 8'h01, 8'h55);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h55) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0x55 failed. Expected 0x55, got 0x%h", read_data);

        i2c_write(I2C_ADR, 8'h01, 8'hAA);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'hAA) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0xAA failed. Expected 0xAA, got 0x%h", read_data);
        $display("Read pattern tests passed");

        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
