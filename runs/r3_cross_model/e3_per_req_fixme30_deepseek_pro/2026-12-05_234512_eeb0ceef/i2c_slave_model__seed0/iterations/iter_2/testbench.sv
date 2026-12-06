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
    assign sda = sda_drv_en ? sda_drv : 1'bz;

    // Pull-up for SDA
    pullup(sda);

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period -> 1MHz I2C clock
    localparam CLK_HALF = CLK_PERIOD / 2;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Task to generate I2C start condition
    task i2c_start;
        begin
            sda_drv_en = 1;
            sda_drv = 1;
            scl = 1;
            #(CLK_HALF);
            sda_drv = 0; // SDA goes low while SCL is high
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to generate I2C stop condition
    task i2c_stop;
        begin
            sda_drv_en = 1;
            sda_drv = 0;
            scl = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_drv = 1; // SDA goes high while SCL is high
            #(CLK_HALF);
            scl = 0;
            sda_drv_en = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to send a byte and optionally check ACK
    task i2c_send_byte;
        input [7:0] data;
        input check_ack;
        output ack_received;
        integer i;
        begin
            ack_received = 0;
            sda_drv_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data[i];
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
                #(CLK_HALF);
            end
            // Release SDA for ACK
            sda_drv_en = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF/2);
            // Sample ACK
            ack_received = (sda === 1'b0);
            #(CLK_HALF/2);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to read a byte and send ACK/NACK
    task i2c_read_byte;
        input send_ack;
        output [7:0] data;
        integer i;
        begin
            data = 8'h00;
            sda_drv_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF/2);
                data[i] = sda;
                #(CLK_HALF/2);
                scl = 0;
                #(CLK_HALF);
            end
            // Send ACK/NACK
            sda_drv_en = 1;
            sda_drv = send_ack ? 1'b0 : 1'b1;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_drv_en = 0;
        end
    endtask

    // Task to write a byte to a specific memory address
    task i2c_write_mem;
        input [7:0] mem_addr;
        input [7:0] data;
        reg ack;
        begin
            i2c_start();
            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for device address in write_mem");
            // Send memory address
            i2c_send_byte(mem_addr, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for memory address in write_mem");
            // Send data
            i2c_send_byte(data, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data in write_mem");
            i2c_stop();
        end
    endtask

    // Task to read a byte from a specific memory address
    task i2c_read_mem;
        input [7:0] mem_addr;
        output [7:0] data;
        reg ack;
        begin
            i2c_start();
            // Send device address with write bit (0) to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for device address in read_mem");
            // Send memory address
            i2c_send_byte(mem_addr, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for memory address in read_mem");
            // Repeated start
            i2c_start();
            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for device address with read bit");
            // Read data byte, send NACK
            i2c_read_byte(0, data);
            i2c_stop();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 0;
        sda_drv_en = 0;
        sda_drv = 1;

        // Wait for initial stabilization
        #100;

        // Pre-load memory with known values for read tests
        i2c_write_mem(8'h00, 8'hA5);
        i2c_write_mem(8'h01, 8'h5A);
        i2c_write_mem(8'h02, 8'hFF);
        i2c_write_mem(8'h03, 8'h00);

        // ============================================
        // Test 1: read_after_ack
        // Description: In slave_ack state, for read operations,
        // the module transitions to data state and drives MSB of mem_do onto SDA.
        // ============================================
        begin
            reg [7:0] read_data;
            reg ack;
            integer i;
            reg [7:0] expected_data;

            // Read from address 0x00 (expected 0xA5)
            i2c_start();
            // Send device address with write bit to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test1: No ACK for device address (write)");
            // Send memory address 0x00
            i2c_send_byte(8'h00, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test1: No ACK for memory address");
            // Repeated start
            i2c_start();
            // Send device address with read bit
            i2c_send_byte({I2C_ADR, 1'b1}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test1: No ACK for device address (read)");

            // After ACK, DUT should be in slave_ack state, then transition to data state
            // and start driving MSB of mem_do (0xA5 = 8'b10100101, MSB=1)
            // We need to check that SDA is driven with MSB before first SCL rising edge in data state.
            // According to I2C spec, data is set up before SCL rising edge.
            // The DUT uses #1 delays, so we need to wait a bit after ACK.

            // After the 9th SCL falling edge (ACK bit), the DUT transitions to data state
            // and drives SDA with MSB of mem_do.
            // Let's sample SDA after a small delay following the ACK clock low.

            // The ACK bit was just completed. SCL is low after the ACK.
            // Wait for DUT to update SDA with MSB
            #50;

            // Now SDA should be driven by DUT with MSB of 0xA5 (which is 1)
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test1: After read ACK, SDA should be MSB of mem_do (1), got %b", sda);
            end

            // Now read the full byte
            i2c_read_byte(0, read_data); // Send NACK after read

            expected_data = 8'hA5;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test1: Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            i2c_stop();

            $display("Test1 (read_after_ack) PASSED: Read data = 0x%02h, MSB correctly driven", read_data);
        end

        // ============================================
        // Test 2: write_after_ack
        // Description: In slave_ack state, for write operations,
        // the module transitions to get_mem_adr state.
        // ============================================
        begin
            reg ack;
            reg [7:0] read_back_data;

            // Perform a write operation and verify it works correctly
            // This implicitly tests that after slave_ack for write, it goes to get_mem_adr
            i2c_start();
            // Send device address with write bit
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test2: No ACK for device address (write)");

            // After ACK, DUT should transition to get_mem_adr state.
            // We verify this by successfully sending a memory address and getting ACK.
            // If DUT were not in get_mem_adr state, it wouldn't ACK the memory address.

            // Send memory address 0x01
            i2c_send_byte(8'h01, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test2: No ACK for memory address - DUT not in get_mem_adr state");

            // Send data byte 0x3C
            i2c_send_byte(8'h3C, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test2: No ACK for data byte");

            i2c_stop();

            // Verify data was written correctly by reading it back
            i2c_read_mem(8'h01, read_back_data);
            if (read_back_data !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test2: Write verification failed. Expected 0x3C, got 0x%02h", read_back_data);
            end

            $display("Test2 (write_after_ack) PASSED: Write to mem[1] = 0x3C verified");
        end

        // ============================================
        // Test 3: Additional read_after_ack with different data pattern
        // ============================================
        begin
            reg [7:0] read_data;
            reg ack;
            reg [7:0] expected_data;

            // Read from address 0x02 (expected 0xFF)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test3: No ACK for device address (write)");
            i2c_send_byte(8'h02, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test3: No ACK for memory address");
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test3: No ACK for device address (read)");

            // Check MSB of 0xFF (MSB=1)
            #50;
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test3: After read ACK, SDA should be MSB of mem_do (1), got %b", sda);
            end

            i2c_read_byte(0, read_data);
            expected_data = 8'hFF;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test3: Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end
            i2c_stop();

            $display("Test3 (read_after_ack with 0xFF) PASSED");
        end

        // ============================================
        // Test 4: read_after_ack with MSB=0
        // ============================================
        begin
            reg [7:0] read_data;
            reg ack;
            reg [7:0] expected_data;

            // Read from address 0x03 (expected 0x00)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test4: No ACK for device address (write)");
            i2c_send_byte(8'h03, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test4: No ACK for memory address");
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test4: No ACK for device address (read)");

            // Check MSB of 0x00 (MSB=0)
            #50;
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test4: After read ACK, SDA should be MSB of mem_do (0), got %b", sda);
            end

            i2c_read_byte(0, read_data);
            expected_data = 8'h00;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test4: Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end
            i2c_stop();

            $display("Test4 (read_after_ack with 0x00) PASSED");
        end

        // ============================================
        // Test 5: write_after_ack with multiple writes
        // ============================================
        begin
            reg ack;
            reg [7:0] read_back_data;

            // Write to address 0x02 with new value
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test5: No ACK for device address (write)");
            i2c_send_byte(8'h02, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test5: No ACK for memory address");
            i2c_send_byte(8'h7E, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test5: No ACK for data byte");
            i2c_stop();

            // Verify
            i2c_read_mem(8'h02, read_back_data);
            if (read_back_data !== 8'h7E) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test5: Write verification failed. Expected 0x7E, got 0x%02h", read_back_data);
            end

            $display("Test5 (write_after_ack multiple) PASSED");
        end

        // ============================================
        // Test 6: Verify bit counter reload after slave_ack for read
        // ============================================
        begin
            reg [7:0] read_data;
            reg ack;
            reg [7:0] expected_data;

            // Read from address 0x00 (expected 0xA5)
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test6: No ACK for device address (write)");
            i2c_send_byte(8'h00, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test6: No ACK for memory address");
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b1}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test6: No ACK for device address (read)");

            // Read the full byte - if bit counter was reloaded correctly, we'll get all 8 bits
            i2c_read_byte(0, read_data);
            expected_data = 8'hA5;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test6: Read data mismatch. Bit counter may not have reloaded. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end
            i2c_stop();

            $display("Test6 (bit counter reload for read) PASSED");
        end

        // ============================================
        // Test 7: Verify bit counter reload after slave_ack for write
        // ============================================
        begin
            reg ack;
            reg [7:0] read_back_data;

            // Write to address 0x03 with new value
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test7: No ACK for device address (write)");
            // Send memory address - if bit counter reloaded, this will be received correctly
            i2c_send_byte(8'h03, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test7: No ACK for memory address - bit counter may not have reloaded");
            i2c_send_byte(8'h99, 1, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test7: No ACK for data byte");
            i2c_stop();

            // Verify
            i2c_read_mem(8'h03, read_back_data);
            if (read_back_data !== 8'h99) begin
                $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Test7: Write verification failed. Expected 0x99, got 0x%02h", read_back_data);
            end

            $display("Test7 (bit counter reload for write) PASSED");
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
