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
    localparam SETUP_TIME  = 100;  // SDA setup before SCL rising edge
    localparam HOLD_TIME   = 100;  // SDA hold after SCL falling edge

    //-------------------------------------------------------------------------
    // Low-level I2C bit operations
    // All tasks assume scl is low on entry and leave scl low on exit.
    //-------------------------------------------------------------------------

    // Drive SCL high, wait half period, drive low, wait half period
    task automatic scl_cycle;
        begin
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask

    // Generate start condition: SDA falls while SCL is high
    task automatic start_condition;
        begin
            // Ensure SCL is low first
            scl = 1'b0;
            sda_drive = 1'b1;
            sda_drive_en = 1'b1;
            #HALF_PERIOD;
            // Bring SCL high
            scl = 1'b1;
            #(HALF_PERIOD/2);
            // Drop SDA while SCL is high
            sda_drive = 1'b0;
            #(HALF_PERIOD/2);
            // Bring SCL low
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask

    // Generate stop condition: SDA rises while SCL is high
    task automatic stop_condition;
        begin
            // Ensure SCL is low, SDA is low
            scl = 1'b0;
            sda_drive = 1'b0;
            sda_drive_en = 1'b1;
            #HALF_PERIOD;
            // Bring SCL high
            scl = 1'b1;
            #(HALF_PERIOD/2);
            // Raise SDA while SCL is high
            sda_drive = 1'b1;
            #(HALF_PERIOD/2);
            // Bring SCL low
            scl = 1'b0;
            #HALF_PERIOD;
            // Release SDA
            sda_drive_en = 1'b0;
            #HALF_PERIOD;
        end
    endtask

    // Send one byte (MSB first) and optionally check for ACK from slave.
    // Returns 1 if ACK was received (SDA low), 0 if NACK (SDA high).
    task automatic send_byte;
        input  [7:0] data;
        input        check_ack;
        output reg   ack_received;
        integer i;
        begin
            ack_received = 1'b0;
            sda_drive_en = 1'b1;
            // Send 8 bits, MSB first
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl_cycle();
            end
            // Release SDA for ACK bit
            sda_drive_en = 1'b0;
            #SETUP_TIME;
            // Generate 9th clock pulse for ACK
            scl = 1'b1;
            #(HALF_PERIOD/2);
            // Sample SDA in the middle of the high phase
            ack_received = (sda_in === 1'b0);
            #(HALF_PERIOD/2);
            scl = 1'b0;
            #HALF_PERIOD;
            if (check_ack && !ack_received) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected ACK (low) but got NACK (high)");
            end
        end
    endtask

    // Read one byte from slave (MSB first) and send ACK or NACK.
    task automatic read_byte;
        output reg [7:0] data;
        input  reg       send_ack; // 1 = ACK (SDA low), 0 = NACK (SDA high)
        integer i;
        begin
            data = 8'h00;
            sda_drive_en = 1'b0; // Release SDA, slave will drive
            // Read 8 bits, MSB first
            for (i = 7; i >= 0; i--) begin
                scl = 1'b1;
                #(HALF_PERIOD/2);
                data[i] = sda_in;
                #(HALF_PERIOD/2);
                scl = 1'b0;
                #HALF_PERIOD;
            end
            // Send ACK/NACK bit
            sda_drive_en = 1'b1;
            sda_drive = send_ack ? 1'b0 : 1'b1;
            #SETUP_TIME;
            scl_cycle();
            sda_drive_en = 1'b0;
        end
    endtask

    //-------------------------------------------------------------------------
    // High-level transaction tasks
    //-------------------------------------------------------------------------

    // Write a single byte to a memory address
    task automatic write_mem;
        input [7:0] mem_addr;
        input [7:0] mem_data;
        reg ack;
        begin
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(mem_addr, 1, ack);
            send_byte(mem_data, 1, ack);
            stop_condition();
            #(HALF_PERIOD*4);
        end
    endtask

    // Read a single byte from a memory address.
    // send_ack_after_data: 1 = ACK (continue), 0 = NACK (stop)
    task automatic read_mem;
        input  [7:0] mem_addr;
        input        send_ack_after_data;
        output reg [7:0] read_data;
        reg ack;
        begin
            // Set memory address with a write
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(mem_addr, 1, ack);
            stop_condition();
            #(HALF_PERIOD*4);

            // Read from that address
            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1, ack);
            read_byte(read_data, send_ack_after_data);
            stop_condition();
            #(HALF_PERIOD*4);
        end
    endtask

    //-------------------------------------------------------------------------
    // Main test procedure
    //-------------------------------------------------------------------------
    initial begin
        // Initialize signals
        scl = 1'b0;
        sda_drive = 1'b1;
        sda_drive_en = 1'b0;
        #(HALF_PERIOD*10); // Initial delay to let DUT settle

        $display("Starting REQ_DATA_ACK_STATE tests...");

        // Pre-condition: Write known data to memory for read tests
        write_mem(8'h00, 8'hAA); // mem[0] = 0xAA
        write_mem(8'h01, 8'h55); // mem[1] = 0x55

        // ============================================
        // Test 1: read_continue
        // In data_ack state for read operation, if master sends ACK (0),
        // DUT should transition back to data state and continue sending
        // the next byte.
        // ============================================
        begin
            reg [7:0] data1;
            reg [7:0] data2;
            reg ack;
            $display("Test 1: read_continue - Master sends ACK after read, expects DUT to continue");

            // Set memory address to 0
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(8'h00, 1, ack);
            stop_condition();
            #(HALF_PERIOD*4);

            // Read with ACK (continue)
            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1, ack);
            read_byte(data1, 1'b1); // ACK = continue

            if (data1 !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue: Expected first byte 0xAA, got 0x%02X", data1);
            end

            // After ACK, DUT should go back to data state and send next byte (mem[1] = 0x55)
            read_byte(data2, 1'b0); // NACK = stop

            if (data2 !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue: Expected second byte 0x55, got 0x%02X", data2);
            end

            stop_condition();
            #(HALF_PERIOD*4);

            $display("Test 1 PASSED: read_continue works correctly");
        end

        // ============================================
        // Test 2: read_stop
        // In data_ack state for read operation, if master sends NACK (1),
        // DUT should transition to idle state and stop sending data.
        // ============================================
        begin
            reg [7:0] data;
            reg ack;
            $display("Test 2: read_stop - Master sends NACK after read, expects DUT to go to idle");

            // Read from address 0 with NACK
            read_mem(8'h00, 1'b0, data);

            if (data !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_stop: Expected data 0xAA, got 0x%02X", data);
            end

            // After NACK, DUT should go to idle.
            // Verify by performing a new write transaction to a different address
            write_mem(8'h01, 8'hCC);

            // Read back to confirm DUT was responsive
            read_mem(8'h01, 1'b0, data);

            if (data !== 8'hCC) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_stop: DUT not in idle after NACK, or memory corrupted. Expected 0xCC, got 0x%02X", data);
            end

            $display("Test 2 PASSED: read_stop works correctly");
        end

        // ============================================
        // Test 3: write_continue
        // In data_ack state for write operation, DUT should transition
        // back to data state to receive next byte. The bit counter is reloaded.
        // ============================================
        begin
            reg [7:0] data;
            reg ack;
            $display("Test 3: write_continue - After write data_ack, DUT goes to data state for next byte");

            // Start a write transaction with multiple data bytes
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(8'h02, 1, ack); // memory address 2

            // Send first data byte
            send_byte(8'h11, 1, ack); // mem[2] = 0x11
            // After ACK, DUT should be in data state, ready for next byte

            // Send second data byte
            send_byte(8'h22, 1, ack); // mem[2] = 0x22 (overwrites 0x11)

            // Send third data byte to same address (overwrites again)
            send_byte(8'h33, 1, ack); // mem[2] = 0x33 (overwrites 0x22)

            stop_condition();
            #(HALF_PERIOD*4);

            // Read back address 2 to verify last write
            read_mem(8'h02, 1'b0, data);

            if (data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] write_continue: Expected last written data 0x33 at addr 2, got 0x%02X", data);
            end

            $display("Test 3 PASSED: write_continue works correctly");
        end

        // ============================================
        // Test 4: Bit counter reload in data_ack
        // After data_ack, bit_cnt should be reloaded to 7 for next byte.
        // Verify indirectly by sending a full byte after data_ack and
        // checking that it is properly received (ACK is generated).
        // ============================================
        begin
            reg [7:0] rd_data;
            reg ack;
            $display("Test 4: Bit counter reload in data_ack for write");

            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(8'h03, 1, ack); // memory address 3

            // Send first byte
            send_byte(8'hAA, 1, ack);
            // After ACK, bit counter should be reloaded.

            // Send second byte - if bit counter not reloaded, it would fail
            send_byte(8'hBB, 1, ack);

            stop_condition();
            #(HALF_PERIOD*4);

            // Read back
            read_mem(8'h03, 1'b0, rd_data);

            if (rd_data !== 8'hBB) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Bit counter reload: Expected 0xBB, got 0x%02X", rd_data);
            end

            $display("Test 4 PASSED: Bit counter reload works correctly");
        end

        // ============================================
        // Test 5: read_continue multiple bytes
        // Verify that after read_continue, DUT stays in data state
        // and continues sending data. Tests state transitions after ACK.
        // ============================================
        begin
            reg [7:0] d1;
            reg [7:0] d2;
            reg ack;
            $display("Test 5: read_continue multiple bytes (verify state transitions)");

            // Set up memory
            write_mem(8'h00, 8'hDE);
            write_mem(8'h01, 8'hAD);

            // Read from address 0 with ACK, then read next byte with NACK
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(8'h00, 1, ack);
            stop_condition();
            #(HALF_PERIOD*4);

            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1, ack);

            // Read first byte with ACK
            read_byte(d1, 1'b1); // ACK
            // Read second byte with NACK
            read_byte(d2, 1'b0); // NACK

            stop_condition();
            #(HALF_PERIOD*4);

            // Check that we got valid data
            if (d1 !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue multi: First byte expected 0xDE, got 0x%02X", d1);
            end
            // Second byte should be from the next memory address (mem[1] = 0xAD)
            if (d2 !== 8'hAD) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] read_continue multi: Second byte expected 0xAD, got 0x%02X", d2);
            end

            $display("Test 5 PASSED: read_continue multiple bytes works (d1=0x%02X, d2=0x%02X)", d1, d2);
        end

        // ============================================
        // Test 6: write_continue with address auto-increment
        // Verify that after write data_ack, DUT goes to data state
        // and the memory address increments for subsequent writes.
        // ============================================
        begin
            reg [7:0] rd_data;
            reg ack;
            $display("Test 6: write_continue with address auto-increment");

            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1, ack);
            send_byte(8'h00, 1, ack); // memory address 0

            // Write multiple bytes - each should go to consecutive addresses
            send_byte(8'h10, 1, ack); // mem[0] = 0x10
            send_byte(8'h20, 1, ack); // mem[1] = 0x20
            send_byte(8'h30, 1, ack); // mem[2] = 0x30

            stop_condition();
            #(HALF_PERIOD*4);

            // Verify each address
            read_mem(8'h00, 1'b0, rd_data);
            if (rd_data !== 8'h10) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] write_continue auto-inc: Expected 0x10 at addr 0, got 0x%02X", rd_data);
            end

            read_mem(8'h01, 1'b0, rd_data);
            if (rd_data !== 8'h20) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] write_continue auto-inc: Expected 0x20 at addr 1, got 0x%02X", rd_data);
            end

            read_mem(8'h02, 1'b0, rd_data);
            if (rd_data !== 8'h30) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] write_continue auto-inc: Expected 0x30 at addr 2, got 0x%02X", rd_data);
            end

            $display("Test 6 PASSED: write_continue with address auto-increment works");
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
