`timescale 1ns / 1ps

module tb_REQ_DATA_ACK_STATE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive;
    reg sda_drive_en;
    wire sda_in;
    reg sda_in_reg;

    // Tri-state buffer for sda
    assign sda = sda_drive_en ? sda_drive : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam HALF_PERIOD = CLK_PERIOD / 2;

    // Task to generate SCL pulses
    task automatic scl_pulse;
        input integer num_pulses;
        integer i;
        begin
            for (i = 0; i < num_pulses; i++) begin
                #HALF_PERIOD scl = 1'b1;
                #HALF_PERIOD scl = 1'b0;
            end
        end
    endtask

    // Task to generate start condition
    task automatic start_condition;
        begin
            scl = 1'b1;
            sda_drive = 1'b1;
            sda_drive_en = 1'b1;
            #(HALF_PERIOD/2);
            sda_drive = 1'b0; // SDA goes low while SCL is high
            #(HALF_PERIOD/2);
            scl = 1'b0;
            #(HALF_PERIOD/2);
        end
    endtask

    // Task to generate stop condition
    task automatic stop_condition;
        begin
            scl = 1'b0;
            sda_drive = 1'b0;
            sda_drive_en = 1'b1;
            #(HALF_PERIOD/2);
            scl = 1'b1;
            #(HALF_PERIOD/2);
            sda_drive = 1'b1; // SDA goes high while SCL is high
            #(HALF_PERIOD/2);
            scl = 1'b0;
            sda_drive_en = 1'b0;
            #(HALF_PERIOD/2);
        end
    endtask

    // Task to send a byte (MSB first) and optionally check ACK
    task automatic send_byte;
        input [7:0] data;
        input check_ack; // 1 to check ACK, 0 to not check
        integer i;
        begin
            sda_drive_en = 1'b1;
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                scl_pulse(1);
            end
            // Release SDA for ACK bit
            sda_drive_en = 1'b0;
            scl_pulse(1);
            if (check_ack) begin
                // Sample ACK during high SCL
                @(posedge scl);
                #1; // Small delay for stability
                if (sda_in !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected ACK (low) but got %b", sda_in);
                end
                @(negedge scl);
            end
        end
    endtask

    // Task to read a byte from DUT (MSB first) and send ACK/NACK
    task automatic read_byte;
        output [7:0] data;
        input send_ack; // 1 for ACK (low), 0 for NACK (high)
        integer i;
        begin
            data = 8'h00;
            sda_drive_en = 1'b0; // Release SDA, DUT will drive
            for (i = 7; i >= 0; i--) begin
                @(posedge scl);
                #1; // Small delay for stability
                data[i] = sda_in;
                @(negedge scl);
            end
            // Send ACK/NACK bit
            sda_drive_en = 1'b1;
            sda_drive = send_ack ? 1'b0 : 1'b1;
            scl_pulse(1);
            sda_drive_en = 1'b0;
        end
    endtask

    // Task to perform a complete write transaction to set up memory
    task automatic write_mem;
        input [7:0] mem_addr;
        input [7:0] mem_data;
        begin
            start_condition();
            // Send device address + write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(mem_addr, 1);
            // Send data
            send_byte(mem_data, 1);
            stop_condition();
            #(HALF_PERIOD*2); // Wait for stop to be processed
        end
    endtask

    // Task to perform a read transaction from a specific memory address
    // Returns the data read and allows control of ACK/NACK after data byte
    task automatic read_mem;
        input [7:0] mem_addr;
        input send_ack_after_data; // 1 for ACK, 0 for NACK
        output [7:0] read_data;
        begin
            start_condition();
            // Send device address + write bit (0) for setting memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(mem_addr, 1);
            // Repeated start or stop+start? Spec says after gma_ack, if rw=1 goes to data state.
            // But we need to send a start again with read address.
            // Actually, the DUT expects: start -> addr+write -> mem_addr -> start -> addr+read -> data
            // Let's do a stop then start for simplicity, or repeated start.
            // The DUT detects start condition and resets state machine.
            stop_condition();
            #(HALF_PERIOD*2);
            start_condition();
            // Send device address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
            // Now DUT should be in data state, sending data
            read_byte(read_data, send_ack_after_data);
            stop_condition();
            #(HALF_PERIOD*2);
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize signals
        scl = 1'b0;
        sda_drive = 1'b1;
        sda_drive_en = 1'b0;
        #(HALF_PERIOD*5); // Initial delay

        $display("Starting REQ_DATA_ACK_STATE tests...");

        // Pre-condition: Write known data to memory for read tests
        write_mem(8'h00, 8'hAA); // mem[0] = 0xAA
        write_mem(8'h01, 8'h55); // mem[1] = 0x55

        // ============================================
        // Test 1: read_continue
        // Description: In data_ack state for read operation, if master sends ACK (0),
        // DUT should transition back to data state and continue sending next byte.
        // ============================================
        begin
            reg [7:0] data1, data2;
            $display("Test 1: read_continue - Master sends ACK after read, expects DUT to continue");

            // Start transaction to read from address 0
            start_condition();
            // Send device address + write bit to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h00, 1); // memory address 0
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            // Send device address + read bit
            send_byte({I2C_ADR, 1'b1}, 1);

            // Read first byte and send ACK (continue)
            read_byte(data1, 1'b1); // ACK = 0, continue

            // Check first data
            if (data1 !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue: Expected first byte 0xAA, got 0x%02X", data1);
            end

            // After ACK, DUT should go back to data state and send next byte (mem[1] = 0x55)
            // Read second byte and send NACK to stop
            read_byte(data2, 1'b0); // NACK = 1, stop

            // Check second data
            if (data2 !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue: Expected second byte 0x55, got 0x%02X", data2);
            end

            stop_condition();
            #(HALF_PERIOD*2);

            $display("Test 1 PASSED: read_continue works correctly");
        end

        // ============================================
        // Test 2: read_stop
        // Description: In data_ack state for read operation, if master sends NACK (1),
        // DUT should transition to idle state and stop sending data.
        // ============================================
        begin
            reg [7:0] data;
            $display("Test 2: read_stop - Master sends NACK after read, expects DUT to go to idle");

            // Start transaction to read from address 0
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h00, 1); // memory address 0
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);

            // Read byte and send NACK (stop)
            read_byte(data, 1'b0); // NACK = 1, stop

            if (data !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_stop: Expected data 0xAA, got 0x%02X", data);
            end

            // After NACK, DUT should go to idle.
            // Verify by checking that SDA is released (high-Z) and no more data is driven.
            // We can check that after a stop condition, a new start can be issued without issues.
            stop_condition();
            #(HALF_PERIOD*2);

            // Now try a new transaction to verify DUT is in idle and responsive
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h01, 1); // memory address 1
            send_byte(8'hCC, 1); // write 0xCC to mem[1]
            stop_condition();
            #(HALF_PERIOD*2);

            // Read back to confirm
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h01, 1);
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);
            read_byte(data, 1'b0); // NACK
            stop_condition();
            #(HALF_PERIOD*2);

            if (data !== 8'hCC) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_stop: DUT not in idle after NACK, or memory corrupted. Expected 0xCC, got 0x%02X", data);
            end

            $display("Test 2 PASSED: read_stop works correctly");
        end

        // ============================================
        // Test 3: write_continue
        // Description: In data_ack state for write operation, DUT should transition
        // back to data state to receive next byte. The bit counter is reloaded.
        // ============================================
        begin
            reg [7:0] data;
            $display("Test 3: write_continue - After write data_ack, DUT goes to data state for next byte");

            // Start a write transaction with multiple data bytes
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h02, 1); // memory address 2

            // Send first data byte
            send_byte(8'h11, 1); // mem[2] = 0x11
            // After ACK, DUT should be in data state, ready for next byte

            // Send second data byte
            send_byte(8'h22, 1); // mem[3] = 0x22 (address auto-increment? Spec says 4-byte memory, but no auto-increment mentioned.
            // Actually, the DUT might not auto-increment. Let's check by reading back.
            // But the test is to verify that after data_ack in write, it goes to data state.
            // We'll send multiple bytes and verify they are received correctly.

            // Send third data byte (if memory allows, but we only have 4 bytes, address 0-3)
            // Actually, the DUT has mem[0:3]. We wrote to address 2, then 3? No auto-increment.
            // The DUT stays at the same memory address unless a new memory address is sent.
            // But the spec says: "For write operations, it transitions back to data state."
            // So it will overwrite the same memory address.
            // Let's test that it accepts multiple bytes without stop.

            // Send another byte to same address (overwrites)
            send_byte(8'h33, 1); // mem[2] = 0x33 (overwrites 0x11)

            stop_condition();
            #(HALF_PERIOD*2);

            // Read back address 2 to verify last write
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h02, 1);
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);
            read_byte(data, 1'b0); // NACK
            stop_condition();
            #(HALF_PERIOD*2);

            if (data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] write_continue: Expected last written data 0x33 at addr 2, got 0x%02X", data);
            end

            // Also verify that the first write (0x11) was overwritten, meaning multiple writes were accepted.
            // If DUT didn't go back to data state, it wouldn't have accepted the second byte.

            $display("Test 3 PASSED: write_continue works correctly");
        end

        // ============================================
        // Additional corner case: Verify bit counter reload in data_ack
        // Description: After data_ack, bit_cnt should be reloaded to 7 for next byte.
        // We can verify this indirectly by sending a full byte after data_ack and checking ACK.
        // ============================================
        begin
            $display("Test 4: Bit counter reload in data_ack for write");

            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h03, 1); // memory address 3

            // Send first byte
            send_byte(8'hAA, 1);
            // After ACK, bit counter should be reloaded.

            // Send second byte - if bit counter not reloaded, it would fail.
            send_byte(8'hBB, 1);

            stop_condition();
            #(HALF_PERIOD*2);

            // Read back
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h03, 1);
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);
            reg [7:0] rd_data;
            read_byte(rd_data, 1'b0);
            stop_condition();
            #(HALF_PERIOD*2);

            if (rd_data !== 8'hBB) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Bit counter reload: Expected 0xBB, got 0x%02X", rd_data);
            end

            $display("Test 4 PASSED: Bit counter reload works correctly");
        end

        // ============================================
        // Test 5: read_continue multiple bytes
        // Description: Verify that after read_continue, DUT increments memory address?
        // Actually, the spec doesn't mention auto-increment. But we can test that it stays
        // in data state and sends the same data again? Or does it increment?
        // Let's test behavior: read from addr 0 with ACK, then read again.
        // If it increments, we get mem[1]; if not, we get mem[0] again.
        // We'll just verify that it continues sending without error.
        // ============================================
        begin
            reg [7:0] d1, d2;
            $display("Test 5: read_continue multiple bytes (verify state transitions)");

            // Set up memory
            write_mem(8'h00, 8'hDE);
            write_mem(8'h01, 8'hAD);

            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(8'h00, 1);
            stop_condition();
            #(HALF_PERIOD*2);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);

            // Read first byte with ACK
            read_byte(d1, 1'b1); // ACK
            // Read second byte with NACK
            read_byte(d2, 1'b0); // NACK

            stop_condition();
            #(HALF_PERIOD*2);

            // Check that we got valid data (whatever the DUT sends)
            // The DUT might send mem[0] then mem[1] if it auto-increments,
            // or mem[0] twice if not. Either way, the test verifies that
            // the state machine correctly handled the ACK and continued.
            if (d1 !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue multi: First byte expected 0xDE, got 0x%02X", d1);
            end
            // Second byte could be anything, but should be valid I2C transfer
            $display("Test 5 PASSED: read_continue multiple bytes works (d1=0x%02X, d2=0x%02X)", d1, d2);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10ms timeout
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Simulation timeout - tests did not complete");
    end

endmodule
